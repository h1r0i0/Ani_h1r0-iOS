"""Extract only API route metadata from locally recovered Retrofit declarations."""
import collections,json,pathlib,re,sys
root=pathlib.Path(sys.argv[1])
route=re.compile(r'@(?:[\w.]+\.)?(GET|POST|PUT|PATCH|DELETE)\s*\(\s*"([A-Za-z0-9_./{}-]+)"\s*\)')
field=re.compile(r'@(?:[\w.]+\.)?(Field|Query|Path)\s*\(\s*"([A-Za-z0-9_-]+)"')
rows=set()
for p in root.rglob("*.java"):
    s=p.read_text(errors="replace")
    for m in route.finditer(s):
        # The declaration ends at its first semicolon; ignore subsequent methods.
        tail=s[m.end():].split(";",1)[0][:2000]
        if "@" not in tail and "(" not in tail: continue
        fields=tuple(sorted(set(field.findall(tail))))
        # No headers, credentials, URL values, request bodies or source excerpts.
        rows.add((m[1],m[2],fields))
result=[{"method":a,"route":b,"parameters":[{"kind":k,"name":v} for k,v in c]} for a,b,c in sorted(rows)]
out={"route_count":len(result),"routes":result}
pathlib.Path(sys.argv[2]).write_text(json.dumps(out,indent=2)+"\n")
print("ROUTE_COUNT",len(result))
# Only a limited group of standard user-facing routes, not privileged/admin routes.
for r in result:
    if re.search(r'(^|/)(auth|login|search|release|profile|favorite|episode)(/|$)',r["route"],re.I) and not re.search(r'admin|token|secret|captcha|report|moder|delete|ban|edit|remove|change|password|recover|register|sign|upload|vote',r["route"],re.I):
        print("CONTRACT",json.dumps(r,separators=(",",":")))
