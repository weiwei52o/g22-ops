import socket
for port in (18001,18002):
    s=socket.socket(); s.settimeout(3)
    try:
        s.connect(('127.0.0.1',port)); print(port,'connected ok')
        try:
            d=s.recv(64); print('  recv:',d[:64])
        except Exception as e: print('  recv none:',e)
    except Exception as e: print(port,'fail',e)
    finally: s.close()
