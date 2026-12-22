import sys
def rc4(key, data):
    S=list(range(256)); j=0
    for i in range(256):
        j=(j+S[i]+key[i%len(key)])%256
        S[i],S[j]=S[j],S[i]
    out=bytearray(); i=j=0
    for b in data:
        i=(i+1)%256; j=(j+S[i])%256
        S[i],S[j]=S[j],S[i]
        out.append(b ^ S[(S[i]+S[j])%256])
    return bytes(out)

for p in [r"D:\MabinogiPotato\launcher.ini"]:
    raw=open(p,'rb').read()
    print("=== ",p,"size",len(raw),"head",raw[:10])
    if raw[:6]==b'RC4_INI':
        txt=rc4(b"Your32ByteFixedKeyHere123456", raw[6:]).decode('utf-8',errors='replace')
    else:
        txt=raw.decode('utf-8',errors='replace')
    for line in txt.splitlines():
        if any(k in line.lower() for k in ['url','list','version','path','pack','data']):
            print(line)
