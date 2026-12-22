import socket
for host in ('::1','127.0.0.1','0.0.0.0'):
    s=socket.socket(socket.AF_INET6 if ':' in host else socket.AF_INET); s.settimeout(3)
    try:
        s.connect((host,18002)); print(host,'connect ok')
    except Exception as e: print(host,'fail',e)
    finally: s.close()
