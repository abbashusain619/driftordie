package com.godot.game.app;

import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.content.pm.InstallSourceInfo;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.content.pm.SigningInfo;
import android.os.Build;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.nio.charset.StandardCharsets;
import java.security.KeyFactory;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.PublicKey;
import java.security.SecureRandom;
import java.security.spec.X509EncodedKeySpec;
import java.util.Locale;

import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

public class DriftSecurityPlugin extends GodotPlugin {
    private static final String EXPECTED_PACKAGE = "com.ashypanda.driftordie";
    private static final String PINNED_PLAY_CERT_SHA256 = "2E9019C97CD2F014E1175C8E4B582D02840AB348A7EEF40418BEF0A7EC73B2CB";
    private static final String PLAY_STORE_INSTALLER = "com.android.vending";
    private static final String KEYSTORE_PROVIDER = "AndroidKeyStore";
    private static final String KEY_ALIAS = "driftordie_save_wrap_v1";
    private static final String PREFS_NAME = "driftordie_sec_prefs";
    private static final String PREF_WRAPPED_KEY = "wrapped_key";
    private static final String PREF_WRAPPED_IV = "wrapped_iv";
    private static final String AES_GCM_TRANSFORM = "AES/GCM/NoPadding";
    private static final int GCM_TAG_BITS = 128;
    private static final int MASTER_KEY_BYTES = 32;

    public DriftSecurityPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "DriftSecurity";
    }

    @UsedByGodot
    @SuppressWarnings("deprecation")
    public String getSigningCertSha256() {
        Context ctx = getContext();
        if (ctx == null) {
            return "";
        }
        try {
            PackageManager pm = ctx.getPackageManager();
            String pkg = ctx.getPackageName();
            Signature[] signatures = null;
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageInfo info = pm.getPackageInfo(pkg, PackageManager.GET_SIGNING_CERTIFICATES);
                SigningInfo signingInfo = info.signingInfo;
                if (signingInfo != null) {
                    signatures = signingInfo.hasMultipleSigners()
                            ? signingInfo.getApkContentsSigners()
                            : signingInfo.getSigningCertificateHistory();
                }
            } else {
                PackageInfo info = pm.getPackageInfo(pkg, PackageManager.GET_SIGNATURES);
                signatures = info.signatures;
            }
            if (signatures == null || signatures.length == 0 || signatures[0] == null) {
                return "";
            }
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] digest = md.digest(signatures[0].toByteArray());
            return bytesToHexUpper(digest);
        } catch (Exception ignored) {
            return "";
        }
    }

    @UsedByGodot
    @SuppressWarnings("deprecation")
    public String getInstallerPackage() {
        Context ctx = getContext();
        if (ctx == null) {
            return "";
        }
        try {
            PackageManager pm = ctx.getPackageManager();
            String pkg = ctx.getPackageName();
            String installer;
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                InstallSourceInfo src = pm.getInstallSourceInfo(pkg);
                installer = src != null ? src.getInstallingPackageName() : null;
            } else {
                installer = pm.getInstallerPackageName(pkg);
            }
            return installer != null ? installer : "";
        } catch (Exception ignored) {
            return "";
        }
    }

    @UsedByGodot
    public boolean isAppDebuggable() {
        Context ctx = getContext();
        if (ctx == null) {
            return true;
        }
        return (ctx.getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0;
    }

    @UsedByGodot
    public boolean checkAppIntegrity(String expectedCertSha256, boolean requirePlayStore) {
        Context ctx = getContext();
        if (ctx == null) {
            return false;
        }
        if (isAppDebuggable()) {
            return false;
        }
        if (!EXPECTED_PACKAGE.equals(ctx.getPackageName())) {
            return false;
        }
        String actual = getSigningCertSha256();
        if (actual.isEmpty()) {
            return false;
        }
        byte[] actualBytes = actual.getBytes(StandardCharsets.US_ASCII);
        if (!PINNED_PLAY_CERT_SHA256.isEmpty()) {
            byte[] pinnedBytes = PINNED_PLAY_CERT_SHA256.getBytes(StandardCharsets.US_ASCII);
            if (!MessageDigest.isEqual(actualBytes, pinnedBytes)) {
                return false;
            }
        }
        String normalizedExpected = expectedCertSha256 == null
                ? ""
                : expectedCertSha256.replace(":", "").replaceAll("\\s+", "").toUpperCase(Locale.US);
        if (!normalizedExpected.isEmpty()) {
            byte[] expectedBytes = normalizedExpected.getBytes(StandardCharsets.US_ASCII);
            if (!MessageDigest.isEqual(actualBytes, expectedBytes)) {
                return false;
            }
        }
        if (requirePlayStore || !PINNED_PLAY_CERT_SHA256.isEmpty()) {
            if (!PLAY_STORE_INSTALLER.equals(getInstallerPackage())) {
                return false;
            }
        }
        return true;
    }

    @UsedByGodot
    public String getDeviceStorageKeyHex() {
        Context ctx = getContext();
        if (ctx == null) {
            return "";
        }
        try {
            SecretKey wrappingKey = getOrCreateWrappingKey();
            SharedPreferences prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
            String encB64 = prefs.getString(PREF_WRAPPED_KEY, "");
            String ivB64 = prefs.getString(PREF_WRAPPED_IV, "");
            if (encB64 != null && !encB64.isEmpty() && ivB64 != null && !ivB64.isEmpty()) {
                byte[] encBytes = Base64.decode(encB64, Base64.NO_WRAP);
                byte[] ivBytes = Base64.decode(ivB64, Base64.NO_WRAP);
                Cipher dec = Cipher.getInstance(AES_GCM_TRANSFORM);
                dec.init(Cipher.DECRYPT_MODE, wrappingKey, new GCMParameterSpec(GCM_TAG_BITS, ivBytes));
                byte[] raw = dec.doFinal(encBytes);
                if (raw.length == MASTER_KEY_BYTES) {
                    return bytesToHexUpper(raw);
                }
            }
            byte[] fresh = new byte[MASTER_KEY_BYTES];
            new SecureRandom().nextBytes(fresh);
            Cipher enc = Cipher.getInstance(AES_GCM_TRANSFORM);
            enc.init(Cipher.ENCRYPT_MODE, wrappingKey);
            byte[] iv = enc.getIV();
            byte[] wrapped = enc.doFinal(fresh);
            prefs.edit()
                    .putString(PREF_WRAPPED_KEY, Base64.encodeToString(wrapped, Base64.NO_WRAP))
                    .putString(PREF_WRAPPED_IV, Base64.encodeToString(iv, Base64.NO_WRAP))
                    .apply();
            return bytesToHexUpper(fresh);
        } catch (Exception ignored) {
            return "";
        }
    }

    @UsedByGodot
    public boolean verifyPlayPurchaseSignature(String base64PublicKey, String signedData, String signatureBase64) {
        if (base64PublicKey == null || base64PublicKey.isEmpty()
                || signedData == null || signedData.isEmpty()
                || signatureBase64 == null || signatureBase64.isEmpty()) {
            return false;
        }
        try {
            byte[] decodedKey = Base64.decode(base64PublicKey, Base64.DEFAULT);
            X509EncodedKeySpec keySpec = new X509EncodedKeySpec(decodedKey);
            KeyFactory keyFactory = KeyFactory.getInstance("RSA");
            PublicKey publicKey = keyFactory.generatePublic(keySpec);

            byte[] sigBytes = Base64.decode(signatureBase64, Base64.DEFAULT);
            java.security.Signature sig = java.security.Signature.getInstance("SHA1withRSA");
            sig.initVerify(publicKey);
            sig.update(signedData.getBytes(StandardCharsets.UTF_8));
            return sig.verify(sigBytes);
        } catch (Exception ignored) {
            return false;
        }
    }

    private SecretKey getOrCreateWrappingKey() throws Exception {
        KeyStore ks = KeyStore.getInstance(KEYSTORE_PROVIDER);
        ks.load(null);
        if (ks.containsAlias(KEY_ALIAS)) {
            return (SecretKey) ks.getKey(KEY_ALIAS, null);
        }
        KeyGenerator kg = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE_PROVIDER);
        KeyGenParameterSpec spec = new KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT
        )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build();
        kg.init(spec);
        return kg.generateKey();
    }

    private static String bytesToHexUpper(byte[] bytes) {
        char[] hex = "0123456789ABCDEF".toCharArray();
        char[] out = new char[bytes.length * 2];
        for (int i = 0; i < bytes.length; i++) {
            int v = bytes[i] & 0xFF;
            out[i * 2] = hex[v >>> 4];
            out[i * 2 + 1] = hex[v & 0x0F];
        }
        return new String(out);
    }
}
