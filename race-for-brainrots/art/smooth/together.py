# Puts the finished BR_ files together in a few big ones, so that Studio's Import window only has to
# open a few times. Every brainrot stays its own mesh with its own name. They stand in rows of ten,
# 8 apart, in the order of their names: Smooth.luau uses that to see which way Studio turned a file.
# python together.py <folder with the BR_ files> <folder for the big ones> <how many>
import sys,json,struct,glob,os
src,out,parts=sys.argv[1],sys.argv[2],int(sys.argv[3])
GAP,ROW=8,10
files=sorted(glob.glob(src+'/BR_*.glb'),key=lambda f:os.path.basename(f)[3:-4])
each=-(-len(files)//parts)
for n in range(parts):
    big={'asset':{'version':'2.0','generator':'together.py'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'accessors':[],'bufferViews':[],'materials':[],'textures':[],'images':[],'samplers':[]}
    data=bytearray()
    for i in range(n*each,min(len(files),(n+1)*each)):
        b=open(files[i],'rb').read();size=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+size]);bi=b[28+size:]
        at={k:len(big[k]) for k in ('accessors','bufferViews','materials','textures','images','samplers','meshes')}
        assert len(j['meshes'])==1 and set(j)<={'asset','scene','scenes','nodes','meshes','accessors','bufferViews','buffers','materials','textures','images','samplers'},j.keys()
        data+=b'\0'*(-len(data)%4);base=len(data);data+=bi
        for v in j['bufferViews']: big['bufferViews'].append({**v,'buffer':0,'byteOffset':v.get('byteOffset',0)+base})
        for a in j['accessors']: big['accessors'].append({**a,'bufferView':a['bufferView']+at['bufferViews']})
        for m in j.get('images',[]): big['images'].append({**m,'bufferView':m['bufferView']+at['bufferViews'],'name':j['meshes'][0]['name']})
        for m in j.get('samplers',[]): big['samplers'].append(m)
        for m in j.get('textures',[]): big['textures'].append({**m,'source':m['source']+at['images'],**({'sampler':m['sampler']+at['samplers']} if 'sampler' in m else {})})
        for m in j.get('materials',[]):
            m=json.loads(json.dumps(m))
            def fix(x):
                for k,v in x.items():
                    if isinstance(v,dict):
                        if k.endswith('Texture'): v['index']+=at['textures']
                        fix(v)
            fix(m);big['materials'].append(m)
        mesh=j['meshes'][0]
        for p in mesh['primitives']:
            p['attributes']={k:v+at['accessors'] for k,v in p['attributes'].items()}
            if 'indices' in p: p['indices']+=at['accessors']
            if 'material' in p: p['material']+=at['materials']
        big['meshes'].append(mesh)
        node=[x for x in j['nodes'] if 'mesh' in x][0]
        assert not set(node)&{'matrix','rotation','scale','translation'},node
        big['scenes'][0]['nodes'].append(len(big['nodes']))
        big['nodes'].append({'name':mesh['name'],'mesh':at['meshes'],'translation':[i%ROW*GAP,0,i//ROW*GAP]})
    big['buffers']=[{'byteLength':len(data)}]
    big={k:v for k,v in big.items() if v!=[]}
    s=json.dumps(big,separators=(',',':')).encode();s+=b' '*(-len(s)%4);data+=b'\0'*(-len(data)%4)
    name=os.path.join(out,'brainrots-%d-of-%d.glb'%(n+1,parts))
    open(name,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(s)+len(data))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(data),b'BIN\0')+data)
    print(name,len(big['nodes']),'brainrots',os.path.getsize(name)//1024,'KB')
