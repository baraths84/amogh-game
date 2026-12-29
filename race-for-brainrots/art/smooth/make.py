import sys,importlib,os,traceback
from sculpt import build
def every():
    B={}
    for m in('sea','birds','cats','apes','cows','beasts','food','cups','stone','odd'):
        if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)),m+'.py')): B.update(importlib.import_module(m).B)
    import four
    B.update(frog=four.frog,octopus=four.octo,honeypot=four.capy,pizza=four.pizza);return B
if __name__=='__main__':
    B=every();out=os.environ.get('OUT','/tmp/sm')
    for k in sys.argv[1:]:
        try: build(k,B[k](),out=out)
        except Exception: print('FAILED',k);traceback.print_exc()
