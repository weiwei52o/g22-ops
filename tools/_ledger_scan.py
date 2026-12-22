import io,re,os,glob
for p in glob.glob(r"D:\G22_PROJECT_MEMORY\*.md"):
    s=io.open(p,encoding="utf-8",errors="ignore").read()
    for m in re.finditer(r"(?m)^(#{2,4})\s*(BUG|CHG|D|TODO|T-)[^\n]*", s):
        title=m.group(0)
        seg=s[m.start():m.start()+1500]
        st=re.search(r"(?i)状态\s*[:：|\t ]*\s*([^\n|]{1,40})", seg)
        status=st.group(1).strip() if st else "?"
        up=status.upper()
        if ("OPEN" in up) or ("TODO" in up) or ("待" in status) or ("PENDING" in up) or status=="?":
            print(os.path.basename(p),"|",title[:100],"| 状态:",status)
