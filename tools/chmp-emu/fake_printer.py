# Fake CHMP printer: logs requests, empty 200 to POST, canned IVEC reply to GET.
import socket,sys,threading
log=open(sys.argv[1],'ab')
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(('127.0.0.1',80)); s.listen(8)
body=b'<?xml version="1.0" encoding="utf-8" ?><cmd xmlns:ivec="http://www.canon.com/ns/cmd/2008/07/common/"><ivec:contents><ivec:operation>GetStatusResponse</ivec:operation><ivec:param_set servicetype="print"><ivec:response>OK</ivec:response></ivec:param_set></ivec:contents></cmd>'
def h(c,i):
  c.settimeout(5); n=0
  while True:
    try: d=c.recv(65536)
    except Exception: break
    if not d: break
    log.write(b'\n### conn%d recv %d bytes\n'%(i,len(d))+d); log.flush()
    if b'\r\n\r\n' not in d: continue
    n+=1
    if d.startswith(b'POST'):
      c.sendall(b'HTTP/1.1 200 OK\r\nMIME-Version: 1.0\r\nConnection: Keep-Alive\r\nX-CHMP-Version: 1.0.0\r\nContent-Length: 0\r\n\r\n')
    else:
      c.sendall(b'HTTP/1.1 200 OK\r\nMIME-Version: 1.0\r\nContent-Type: application/octet-stream\r\nConnection: Keep-Alive\r\nX-CHMP-Version: 1.0.0\r\nContent-Length: %d\r\n\r\n'%len(body)+body)
  c.close()
i=0
s.settimeout(15)
while True:
  try: c,_=s.accept()
  except Exception: break
  i+=1; threading.Thread(target=h,args=(c,i),daemon=True).start()
