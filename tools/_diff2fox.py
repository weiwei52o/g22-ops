cols=[l.strip() for l in open(r"D:\g22\_tools\_petcols.txt",encoding="gbk",errors="replace") if l.strip()]
rows=[l.rstrip("\n") for l in open(r"D:\g22\_tools\_twofox.txt",encoding="gbk",errors="replace") if l.strip()]
print("列数",len(cols),"行数",len(rows))
data=[]
for r in rows:
    v=r.split("|")
    data.append(v)
    #pad
print("字段数",[len(x) for x in data])
a,b=data[0],data[1]
# first row is the lower id = old fox
for i,c in enumerate(cols):
    va=a[i] if i<len(a) else "<缺>"
    vb=b[i] if i<len(b) else "<缺>"
    if va!=vb:
        print(f"{c}: OLD={va[:60]!r}  NEW={vb[:60]!r}")
