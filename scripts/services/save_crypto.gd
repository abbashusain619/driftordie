class_name SaveCrypto
extends RefCounted

const MAGIC_SIZE: int = 8
const IV_SIZE: int = 16
const TAG_SIZE: int = 32
const BLOCK_SIZE: int = 16
const KEY_SIZE: int = 32
const HEADER_SIZE: int = MAGIC_SIZE + IV_SIZE
const MIN_BLOB_SIZE: int = HEADER_SIZE + BLOCK_SIZE + TAG_SIZE
const APP_PEPPER: String = ":a7c9e1f3"
const MAGIC_BYTES: Array[int] = [68, 82, 73, 70, 84, 50, 0, 0]


static func _get_magic() -> PackedByteArray:
	return PackedByteArray(MAGIC_BYTES)


static func derive_master_key(device_key_hex: String) -> PackedByteArray:
	var seed_part: String = device_key_hex if device_key_hex != "" else OS.get_unique_id()
	var material: String = "driftordie:save:v2:" + seed_part + APP_PEPPER
	return _sha256_bytes(material.to_utf8_buffer())


static func _derive_subkey(master_key: PackedByteArray, purpose: String) -> PackedByteArray:
	var buf: PackedByteArray = PackedByteArray()
	buf.append_array(master_key)
	buf.append_array(purpose.to_utf8_buffer())
	return _sha256_bytes(buf)


static func _sha256_bytes(data: PackedByteArray) -> PackedByteArray:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish()


static func _hmac_sha256(key: PackedByteArray, data: PackedByteArray) -> PackedByteArray:
	var hmac: HMACContext = HMACContext.new()
	var err: Error = hmac.start(HashingContext.HASH_SHA256, key)
	if err != OK:
		return PackedByteArray()
	hmac.update(data)
	return hmac.finish()


static func _pkcs7_pad(data: PackedByteArray) -> PackedByteArray:
	var pad_len: int = BLOCK_SIZE - (data.size() % BLOCK_SIZE)
	var out: PackedByteArray = data.duplicate()
	var start: int = out.size()
	out.resize(start + pad_len)
	for i in pad_len:
		out[start + i] = pad_len
	return out


static func _pkcs7_unpad(data: PackedByteArray) -> Dictionary:
	var n: int = data.size()
	if n == 0 or (n % BLOCK_SIZE) != 0:
		return {"ok": false, "bytes": PackedByteArray()}
	var pad_len: int = data[n - 1]
	if pad_len < 1 or pad_len > BLOCK_SIZE or pad_len > n:
		return {"ok": false, "bytes": PackedByteArray()}
	var bad: int = 0
	for i in range(n - pad_len, n):
		bad |= data[i] ^ pad_len
	if bad != 0:
		return {"ok": false, "bytes": PackedByteArray()}
	return {"ok": true, "bytes": data.slice(0, n - pad_len)}


static func _ct_equals(a: PackedByteArray, b: PackedByteArray) -> bool:
	if a.size() != b.size():
		return false
	var diff: int = 0
	for i in a.size():
		diff |= a[i] ^ b[i]
	return diff == 0


static func seal(plaintext: String, master_key: PackedByteArray) -> PackedByteArray:
	if master_key.size() != KEY_SIZE:
		return PackedByteArray()
	var enc_key: PackedByteArray = _derive_subkey(master_key, "enc")
	var mac_key: PackedByteArray = _derive_subkey(master_key, "mac")
	var iv: PackedByteArray = Crypto.new().generate_random_bytes(IV_SIZE)
	var padded: PackedByteArray = _pkcs7_pad(plaintext.to_utf8_buffer())
	var aes: AESContext = AESContext.new()
	if aes.start(AESContext.MODE_CBC_ENCRYPT, enc_key, iv) != OK:
		return PackedByteArray()
	var ciphertext: PackedByteArray = aes.update(padded)
	aes.finish()
	if ciphertext.is_empty():
		return PackedByteArray()
	var payload: PackedByteArray = PackedByteArray()
	payload.append_array(_get_magic())
	payload.append_array(iv)
	payload.append_array(ciphertext)
	var tag: PackedByteArray = _hmac_sha256(mac_key, payload)
	if tag.size() != TAG_SIZE:
		return PackedByteArray()
	payload.append_array(tag)
	return payload


static func unseal(blob: PackedByteArray, master_key: PackedByteArray) -> Dictionary:
	if master_key.size() != KEY_SIZE:
		return {"ok": false, "text": "", "error": "bad_key"}
	if blob.size() < MIN_BLOB_SIZE:
		return {"ok": false, "text": "", "error": "truncated"}
	var magic: PackedByteArray = blob.slice(0, MAGIC_SIZE)
	if not _ct_equals(magic, _get_magic()):
		return {"ok": false, "text": "", "error": "bad_magic"}
	var payload_len: int = blob.size() - TAG_SIZE
	var ciphertext_len: int = payload_len - HEADER_SIZE
	if ciphertext_len <= 0 or (ciphertext_len % BLOCK_SIZE) != 0:
		return {"ok": false, "text": "", "error": "bad_length"}
	var payload: PackedByteArray = blob.slice(0, payload_len)
	var tag: PackedByteArray = blob.slice(payload_len, blob.size())
	var mac_key: PackedByteArray = _derive_subkey(master_key, "mac")
	var expected_tag: PackedByteArray = _hmac_sha256(mac_key, payload)
	if expected_tag.size() != TAG_SIZE or not _ct_equals(tag, expected_tag):
		return {"ok": false, "text": "", "error": "bad_hmac"}
	var enc_key: PackedByteArray = _derive_subkey(master_key, "enc")
	var iv: PackedByteArray = blob.slice(MAGIC_SIZE, HEADER_SIZE)
	var ciphertext: PackedByteArray = blob.slice(HEADER_SIZE, payload_len)
	var aes: AESContext = AESContext.new()
	if aes.start(AESContext.MODE_CBC_DECRYPT, enc_key, iv) != OK:
		return {"ok": false, "text": "", "error": "decrypt_init"}
	var decrypted: PackedByteArray = aes.update(ciphertext)
	aes.finish()
	var unpad: Dictionary = _pkcs7_unpad(decrypted)
	if not bool(unpad["ok"]):
		return {"ok": false, "text": "", "error": "bad_padding"}
	return {"ok": true, "text": (unpad["bytes"] as PackedByteArray).get_string_from_utf8(), "error": ""}


static func hash_token(token: String) -> String:
	return _sha256_bytes(("tok:" + token).to_utf8_buffer()).hex_encode()
