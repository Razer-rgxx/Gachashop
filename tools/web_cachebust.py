#!/usr/bin/env python3
"""웹판 index.html이 부르는 게임 파일 주소에 판 번호를 붙인다(브라우저가 예전 index.pck를 다시 쓰지 않게).
쓰는 법: python3 tools/web_cachebust.py build/web <판 번호>"""
import re, sys, pathlib
d = pathlib.Path(sys.argv[1]); v = sys.argv[2]
p = d / "index.html"
s = p.read_text(encoding="utf-8")
s = s.replace('src="index.js"', f'src="index.js?v={v}"')
s = re.sub(r',"mainPack":"[^"]*"', "", s)
s = s.replace('"executable":"index",', f'"executable":"index","mainPack":"index.pck?v={v}",', 1)
p.write_text(s, encoding="utf-8")
print("cache-bust", v, '"mainPack":"index.pck?v=' + v + '"' in s, f'index.js?v={v}' in s)
