# Gets the finished models ready for Studio: names each BR_<id>, moves it a little forward (that is
# how the game sees which way Studio turned it) and writes down its measurements for Shapes.luau.
# python pack.py <folder with .glb> <folder for the BR_ files>
import sys,json,struct,glob,os,re
src,out=sys.argv[1:3];SHIFT=1.0
names=dict(re.findall(r'^(\w+)\s+(.+)$',open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'names.txt')).read(),re.M))
rows=[]
for f in sorted(glob.glob(src+'/*.glb')):
    k=os.path.basename(f)[:-4];b=open(f,'rb').read()
    n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);bi=bytearray(b[20+n+8:])
    p=j['meshes'][0]['primitives'][0];a=j['accessors'][p['attributes']['POSITION']];v=j['bufferViews'][a['bufferView']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0);xyz=list(struct.unpack_from('<%df'%(a['count']*3),bi,o))
    lo=[min(xyz[i::3]) for i in range(3)];hi=[max(xyz[i::3]) for i in range(3)]
    rows.append((k,[hi[i]-lo[i] for i in range(3)],[(hi[i]+lo[i])/2 for i in range(3)]))
    xyz[2::3]=[z+SHIFT for z in xyz[2::3]];struct.pack_into('<%df'%len(xyz),bi,o,*xyz)
    lo[2]+=SHIFT;hi[2]+=SHIFT;a['min'],a['max']=[struct.unpack('<f',struct.pack('<f',x))[0] for x in lo],[struct.unpack('<f',struct.pack('<f',x))[0] for x in hi]
    for m in j['meshes']: m['name']='BR_'+k
    for m in j['nodes']:
        if 'mesh' in m: m['name']='BR_'+k
    for m in j.get('materials',[]): m['name']='BR_'+k
    s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4)
    open(out+'/BR_'+k+'.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(s)+len(bi))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(bi),b'BIN\0')+bi)
assert not set(names)-{r[0] for r in rows} or len(rows)<100, set(names)-{r[0] for r in rows}
q=lambda v:', '.join('%.3f'%x for x in v)
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../src/shared/Shapes.luau'),'w') as o:
    o.write('''--!strict
-- The smooth brainrots: name, size, and where the middle is, as measured by art/smooth/pack.py.
-- The models themselves are files that get imported into Studio once (see GUIDE.md). A brainrot
-- without its model keeps its look from Looks.luau and its name from Brainrots.luau.
export type Shape = { name: string, size: Vector3, middle: Vector3 }

return {
''')
    for k,s,c in rows: o.write('\t%s = { name = "%s", size = Vector3.new(%s), middle = Vector3.new(%s) },\n'%(k,names[k],q(s),q(c)))
    o.write('} :: { [string]: Shape }\n')
print(len(rows),'models',sum(os.path.getsize(x) for x in glob.glob(out+'/*'))//2**20,'MB')
