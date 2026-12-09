-- issue 9409: RSA_* with >190-byte plaintext or >2048-bit keys
create table rsa_keys (klen int primary key, priv varbinary(16384), pub varbinary(8192));
commit;
insert into rsa_keys (klen, priv) values (256, rsa_private(256));
insert into rsa_keys (klen, priv) values (512, rsa_private(512));
update rsa_keys set pub = rsa_public(priv);
commit;
-- step 2: 2048-bit PKCS_1_5 191-byte round trip
select octet_length(rsa_decrypt(rsa_encrypt(rpad('A', 191, 'A') key pub pkcs_1_5) key priv pkcs_1_5)) as s2 from rsa_keys where klen = 256;
-- step 3: 4096-bit encrypt
select octet_length(rsa_encrypt('0123456789' key pub)) as s3 from rsa_keys where klen = 512;
-- step 4: 4096-bit sign
select octet_length(rsa_sign_hash(crypt_hash('hello' using sha256) key priv)) as s4 from rsa_keys where klen = 512;
-- controls
select octet_length(rsa_decrypt(rsa_encrypt(rpad('A', 190, 'A') key pub pkcs_1_5) key priv pkcs_1_5)) as c2 from rsa_keys where klen = 256;
select octet_length(rsa_encrypt('0123456789' key pub)) as c3 from rsa_keys where klen = 256;
select octet_length(rsa_sign_hash(crypt_hash('hello' using sha256) key priv)) as c4 from rsa_keys where klen = 256;
-- step 4 as reported: return the 4096-bit signature itself
select rsa_sign_hash(crypt_hash('hello' using sha256) key priv) as s4_raw from rsa_keys where klen = 512;
