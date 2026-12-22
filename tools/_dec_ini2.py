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

p=r"D:\MabinogiPotato\launcher.ini"
raw=open(p,'rb').read()
txt=rc4(b"Your32ByteFixedKeyHere123456", raw[6:]).decode('utf-8',errors='replace')
print(txt)
