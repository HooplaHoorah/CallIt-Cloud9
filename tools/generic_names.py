"""Replace real opponent team, league, sponsor and map names in a CALL-IT deck with generic ones."""
import json,re,sys
def ctx(s):
    parts=s.split(' · ')
    head=parts[0]
    c9=head.split(' vs ')[0]
    c9='Cloud9 GC' if c9.endswith('GC') else 'Cloud9'
    out=[f'{c9} vs Rival']
    for p in parts[1:]:
        p=re.sub(r'^.*? - ','',p)            # drop league / event name, keep split/stage + year
        p=re.sub(r'\s*\([^)]*\)','',p)       # drop map names
        out.append(p)
    return ' · '.join(out)
for path in sys.argv[1:]:
    d=json.load(open(path,encoding='utf-8'))
    for c in d['cards']:
        c['context']=ctx(c['context'])
        if c['a']=='CLOUD9': c['b']='RIVAL'
        c['prompt']=c['prompt'].replace('first Baron','first boss objective')
    if 'source' in d: d['source']=str(d['source'])
    json.dump(d,open(path,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
    print(path,len(d['cards']),d['cards'][0])
