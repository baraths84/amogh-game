import sys,importlib,os,traceback
from sculpt import build
def every():
    B={}
    for m in('sea','birds','cats','apes','cows','beasts','food','cups','stone','odd'):
        if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)),m+'.py')): B.update(importlib.import_module(m).B)
    import four
    B.update(frog=four.frog,octopus=four.octo,honeypot=four.capy,pizza=four.pizza);return B
# Round rims and thin things need more triangles than the rest
MORE=dict(drummer=14000,sushi=9000,ufo=9000,bulb=10000,fondue=8000,fries=8000,teapot=8000,turtle=8000,candy=8000,toast=7000,pizza=7000)
if __name__=='__main__':
    B=every();out=os.environ.get('OUT','/tmp/sm')
    for k in sys.argv[1:]:
        try: build(k,B[k](),out=out,tris=MORE.get(k,5000))
        except Exception: print('FAILED',k);traceback.print_exc()
