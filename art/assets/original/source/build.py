"""Blender 4.4 background build. Metres, Z up, front -Y. Separate editable loose parts."""
import bpy,math
from mathutils import Vector as V,Matrix
from math import sin,cos,pi,tau
from pathlib import Path
out=Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
mat=bpy.data.materials.new('B3_Enamel')
mat.use_nodes=True
nt=mat.node_tree
tex=nt.nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(out/'enamel.png'))
tex.image.pack()
tex.interpolation='Closest'
shader=nt.nodes.get('Principled BSDF')
nt.links.new(tex.outputs[0],shader.inputs['Base Color'])
shader.inputs['Roughness'].default_value=.76
verts,faces,uv,smooth=[],[],[],[]
objects=[]
D,S,M,Y,T,R,W,G,GR,DIAL,BIO,ID,HAZ,AID,NUM,LENS=range(16)

def face(indices,t,coords=None,soft=False):
    faces.append(indices)
    smooth.append(soft)
    if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)]
    uv.extend([((64*(t%4)+3+x*58)/256,1-(64*(t//4)+61-y*58)/256) for x,y in coords])

def loft(rings,t,soft=False):
    n=len(rings[0])
    start=len(verts)
    for ring in rings:verts.extend(ring)
    for k in range(len(rings)-1):
        for j in range(n):
            a=start+k*n+j
            b=start+k*n+(j+1)%n
            if soft:
                u,v=j/n,(j+1)/n
                face([a,b,b+n,a+n],t,[(u,0),(v,0),(v,1),(u,1)],soft)
            else:
                face([a,b,b+n,a+n],t)
    for k in [0,len(rings)-1]:
        order=list(range(n))
        if k==0:order.reverse()
        face([start+k*n+j for j in order],t,[(.5+.5*cos(j*tau/n),.5+.5*sin(j*tau/n)) for j in order])

def box(p,size,t,r=0,rot=0):
    x,y,z=[a/2 for a in size]
    r=min(r,x*.7,y*.7)
    corners=[(-x,-y),(x,-y),(x,y),(-x,y)] if not r else [(-x+r,-y),(x-r,-y),(x,-y+r),(x,y-r),(x-r,y),(-x+r,y),(-x,y-r),(-x,-y+r)]
    m=Matrix.Rotation(rot,3,'Z')
    loft([[V(p)+m@V((a,b,c)) for a,b in corners] for c in [-z,z]],t)

def tube(a,b,r,t,n=10,end=None):
    axis=V(b)-V(a)
    m=V((0,0,1)).rotation_difference(axis.normalized())
    loft([[V(p)+m@V((rad*cos(i*tau/n),rad*sin(i*tau/n),0)) for i in range(n)] for p,rad in [(a,r),(b,r if end is None else end)]],t,n>=10)

def route(points,r,t,n=8):
    for a,b in zip(points,points[1:]):
        delta=(V(b)-V(a)).normalized()*r*.32
        tube(V(a)-delta,V(b)+delta,r,t,n)

def upright(x,y,z,h,r,t,n=12,end=None):tube((x,y,z),(x,y,z+h),r,t,n,end)
def plate(x,y,z,w,h,t):
    a=len(verts)
    verts.extend([(x+u*w,y,z+v*h) for u,v in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]])
    face(list(range(a,a+4)),t)

def button(x,y,z,r,t):
    tube((x,y,z),(x,y-.02,z),r,D)
    tube((x,y-.02,z),(x,y-.033,z),r*.74,t)

def meter(x,y,z,w):
    box((x,y,z),(w,.042,w*.84),D,.009)
    plate(x,y-.022,z,w*.87,w*.72,DIAL)

def wheel(x,y,r,w):
    for radius,width,t in [(r,w,D),(r*.62,w+.009,M),(r*.31,w+.02,S)]:
        tube((x-width/2,y,r),(x+width/2,y,r),radius,t,12)

def finish(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    assert not mesh.validate() and len(mesh.loops)==len(uv)
    uvs=mesh.uv_layers.new()
    for i,coord in enumerate(uv):uvs.data[i].uv=coord
    for i,flag in enumerate(smooth):mesh.polygons[i].use_smooth=flag
    mesh.materials.append(mat)
    obj=bpy.data.objects.new('b3_'+name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/(obj.name+'.glb')),export_format='GLB',use_selection=True,export_image_format='AUTO',export_animations=False,export_cameras=False)
    obj.select_set(False)
    print('MODEL',obj.name,len(mesh.loop_triangles),list(obj.dimensions))
    objects.append(obj)
    for seq in [verts,faces,uv,smooth]:seq.clear()

# Horizontal compressor with domed ends, twin heads and belt enclosure.
rings=[]
for x,r in [(-.81,.11),(-.77,.23),(-.68,.32),(-.59,.34),(.59,.34),(.68,.32),(.77,.23),(.81,.11)]:
    rings.append([(x,r*cos(tau*j/16),.49+r*sin(tau*j/16)) for j in range(16)])
loft(rings,T,True)
for x in [-.5,.5]:
    box((x,0,.13),(.15,.44,.22),S,.025)
    box((x,0,.029),(.24,.57,.058),D,.025)
    for y in [-.24,.24]:upright(x,y,.057,.024,.028,M,6)
box((0,0,.84),(1.27,.47,.075),S,.03)
box((-.36,-.06,.908),(.35,.20,.089),S,.012)
box((.02,.178,1.075),(1.24,.10,.40),D,.045)
plate(.02,.126,1.08,1.20,.34,GR)
tube((-.59,-.06,1.04),(-.14,-.06,1.04),.156,S,14)
for x in [-.54,-.49,-.44,-.39,-.34,-.29,-.24]:tube((x,-.06,1.04),(x+.019,-.06,1.04),.167,M,12)
tube((-.37,-.06,1.04),(-.37,.14,1.04),.049,D)
box((.32,-.04,.985),(.37,.30,.22),T,.035)
for s in [-1,1]:
    a=V((.32+s*.066,-.04,1.05));v=V((s*.115,0,.26))
    tube(a,a+v,.084,D)
    for j in range(4):tube(a+v*(j*.19+.1),a+v*(j*.19+.18),.105,S)
    tube(a+v*.86,a+v*1.1,.116,M)
route([(.52,-.14,1.30),(.65,-.19,1.30),(.71,-.19,1.21),(.71,-.19,.68)],.021,Y)
upright(-.43,-.25,.65,.21,.021,M)
meter(-.43,-.255,.879,.15)
box((0,-.338,.49),(.4,.025,.14),D)
plate(0,-.352,.49,.37,.125,ID)
finish('compressor')

# Diesel set on a channel skid.
for y in [-.33,.33]:
    box((0,y,.082),(1.84,.12,.164),D,.025)
    for x in [-.61,.61]:box((x,y*1.19,.085),(.24,.012,.058),S)
box((0,0,.23),(1.74,.78,.16),Y,.035)
plate(.53,-.392,.23,.49,.085,HAZ)
box((-.68,0,.79),(.33,.76,1.0),Y,.035)
box((-.68,-.385,.81),(.267,.03,.87),D)
plate(-.68,-.402,.81,.24,.83,GR)
for i in range(10):box((-.849,0,.41+i*.082),(.026,.62,.048),S)
box((-.12,.01,.66),(.72,.52,.64),S,.04)
for i in range(4):
    x=-.42+i*.164
    box((x,-.04,.95),(.14,.57,.25),Y,.022)
    route([(x,-.32,.95),(x,-.37,.91),(x,-.37,.76)],.035,M)
tube((-.47,-.37,.75),(.19,-.37,.75),.054,D)
tube((.16,0,.625),(.81,0,.625),.309,T,16)
for x in [.25,.69,.78]:tube((x,0,.625),(x+.04,0,.625),.32,S,16)
box((.56,0,.924),(.28,.31,.107),D,.016)
box((.56,0,1.07),(.42,.49,.30),Y,.025)
meter(.49,-.26,1.09,.18)
button(.69,-.25,1.1,.047,R)
route([(-.36,0,1.06),(-.36,0,1.26),(-.24,0,1.39),(.45,0,1.39)],.047,D)
tube((-.22,0,1.39),(.26,0,1.39),.106,S,12)
for x in [-.16,.19]:tube((x,0,1.39),(x+.026,0,1.39),.114,M,12)
finish('diesel')

# Salvage overpack.
upright(0,0,0,.84,.29,Y,16,.34)
for z,r,t in [(.01,.303,D),(.16,.318,Y),(.64,.343,Y),(.806,.356,D),(.852,.369,D),(.918,.349,Y)]:
    upright(0,0,z,.049 if z!=.852 else .067,r,t,16)
for j in range(12):
    a=tau*j/12
    box((.358*cos(a),.358*sin(a),.89),(.05,.067,.078),S,0,a)
box((0,-.319,.415),(.239,.028,.232),D)
plate(0,-.334,.415,.224,.216,BIO)
finish('overpack')

# Forks point to the front.
for x in [-.198,.198]:
    box((x,-.12,.114),(.172,1.22,.094),Y,.043)
    wheel(x,-.595,.053,.11)
    box((x,-.45,.162),(.125,.16,.006),S)
    wheel(x*.45,.555,.093,.073)
box((0,.418,.195),(.57,.28,.22),Y,.04)
box((0,.436,.32),(.45,.18,.066),Y,.03)
plate(0,.276,.236,.285,.07,HAZ)
upright(0,.56,.13,.235,.085,S)
upright(0,.56,.365,.13,.05,M)
route([(0,.56,.48),(0,.716,.946)],.036,D)
route([(0,.716,.946),(-.146,.742,1.03),(-.146,.77,1.153),(.146,.77,1.153),(.146,.742,1.03),(0,.716,.946)],.026,D)
finish('pallet_jack')

# Three-sided rolling stock cage, open front.
for x in [-.384,.384]:
    for y in [-.278,.278]:
        wheel(x,y,.073,.045)
        box((x,y,.124),(.082,.05,.10),S)
    for z in [.18,.94,1.77]:box((x,0,z),(.035,.68,.042),M)
    for y in [-.321,.321]:box((x,y,.976),(.04,.04,1.62),T)
    for j in range(6):box((x,-.25+.1*j,.97),(.011,.011,1.60),S)
    for j in range(12):box((x,0,.28+.118*j),(.009,.64,.009),M)
for z in [.184,.94]:box((0,0,z),(.79,.66,.056),T,.014)
for z in [1.77,.57,1.35]:box((0,.32,z),(.76,.022,.032),M)
for j in range(7):box((-.30+.10*j,.32,.98),(.012,.012,1.59),S)
for j in range(12):box((0,.32,.28+.118*j),(.76,.008,.009),M)
box((0,.29,1.50),(.25,.03,.15),S)
plate(0,.273,1.50,.234,.14,NUM)
finish('roll_cage')

# Wall bracket, drain trap, twin spray heads and push paddle.
box((0,.215,.32),(.32,.054,.54),G,.015)
plate(0,.186,.473,.18,.19,AID)
route([(0,.204,.072),(0,-.043,.072),(0,-.043,.20)],.032,S)
# Hollow basin: turn back over the lip to the drain.
loft([[(r*cos(tau*i/16),-.043+r*sin(tau*i/16),z) for i in range(16)]
      for z,r in [(.149,.076),(.268,.211),(.273,.222),(.291,.222),
                  (.292,.200),(.264,.19),(.176,.061)]],G)
upright(0,-.043,.176,.008,.052,D,12)
upright(0,-.043,.18,.121,.018,M,10)
for s in [-1,1]:
    route([(0,-.043,.293),(s*.127,-.043,.314),(s*.115,-.043,.376)],.015,M)
    upright(s*.115,-.043,.372,.048,.036,Y)
    upright(s*.115,-.043,.420,.012,.029,D)
tube((.13,-.04,.242),(.263,-.04,.242),.021,M)
box((.258,-.04,.31),(.09,.029,.127),Y,.012)
finish('eyewash')

# Analogue switchgear.
box((0,0,.09),(.87,.52,.18),D,.026)
box((0,0,1.025),(.845,.483,1.79),T,.025)
for z,h in [(.71,1.10),(1.585,.60)]:
    box((0,-.25,z),(.797,.044,h),S,.014)
    box((0,-.276,z),(.772,.023,h-.03),T,.01)
    for x in [-.36,.36]:
        for k in [-1,1]:button(x,-.286,z+k*(h/2-.048),.013,M)
for x in [-.245,0,.245]:
    meter(x,-.303,1.70,.207)
    for j,t in enumerate([G,R,D]):button(x+(j-1)*.059,-.292,1.524,.023,t)
    box((x,-.301,1.408),(.121,.042,.073),D)
    box((x,-.333,1.408),(.048,.041,.064),W)
plate(0,-.289,.436,.54,.26,GR)
plate(0,-.289,1.034,.21,.124,NUM)
route([(.293,-.278,.79),(.293,-.351,.79),(.293,-.351,1.012),(.293,-.278,1.012)],.019,D)
for z in [.39,1.11,1.67]:upright(-.399,-.271,z,.101,.022,M)
finish('switchgear')

# Wash station, open entrance and grated floor.
box((0,0,.061),(1.02,.98,.122),S,.035)
plate(0,-.491,.068,.86,.067,HAZ)
for i in range(14):box((-.416+i*.064,0,.129),(.039,.859,.015),M)
box((0,.432,1.20),(.963,.051,2.18),T)
for x in [-.47,.47]:
    box((x,0,1.21),(.044,.88,2.19),T)
    box((x,-.452,1.19),(.077,.074,2.19),Y,.013)
    box((x*.94,0,1.101),(.025,.866,.11),M)
    for z in [.25,2.11]:box((x,-.45,z),(.081,.082,.081),D)
box((0,0,2.324),(1.042,1.002,.161),G,.02)
plate(0,-.503,2.324,.135,.135,AID)
for x in [-.284,.284]:plate(x,-.503,2.324,.357,.074,HAZ)
upright(0,0,2.123,.122,.032,M)
upright(0,0,2.068,.085,.155,Y,16,.045)
upright(0,0,2.06,.014,.139,D,16)
route([(-.32,.355,.13),(-.32,.355,2.24)],.029,M)
route([(.32,0,2.26),(.32,0,1.43),(.237,0,1.31),(.397,0,1.31),(.32,0,1.43)],.012,Y)
plate(0,.403,1.626,.34,.34,AID)
finish('wash_booth')

# Twin tripod inspection lights.
for j in range(3):
    a=tau*j/3+.46
    x,y=.431*cos(a),.431*sin(a)
    route([(0,0,.57),(x,y,.03)],.023,Y)
    route([(0,0,.255),(x*.66,y*.66,.21)],.012,S,6)
    upright(x,y,0,.055,.041,D,8)
upright(0,0,.203,.79,.037,Y)
upright(0,0,.948,.497,.024,M)
for z in [.54,.957,1.37]:upright(0,0,z,.066,.048,D)
box((0,0,1.455),(.835,.055,.051),Y)
for s in [-1,1]:
    x=s*.236
    for side in [-1,1]:
        box((x+side*.178,0,1.544),(.02,.036,.19),S)
    tube((x-.187,0,1.63),(x+.187,0,1.63),.023,D)
    box((x,.049,1.66),(.28,.158,.201),S,.033)
    box((x,-.051,1.66),(.341,.103,.247),Y,.018)
    box((x,-.107,1.66),(.30,.023,.207),D)
    plate(x,-.12,1.66,.271,.18,LENS if s<0 else W)
    for k in [-1,0,1]:box((x+k*.086,-.126,1.66),(.009,.009,.207),S)
    route([(x-.092,0,1.761),(x-.092,0,1.839),(x+.092,0,1.839),(x+.092,0,1.761)],.014,D)
route([(-.23,.132,1.603),(-.13,.15,1.295),(0,.041,1.149),(.13,.135,1.244),(.23,.129,1.603)],.012,D,6)
finish('floodlight')

# Gasketed transport case.
for z,w,d,h,t in [(.019,.482,.303,.038,D),(.141,.486,.305,.231,R),(.252,.505,.321,.029,D),(.298,.51,.329,.071,R)]:
    box((0,0,z),(w,d,h),t,.029)
for s in [-1,1]:
    x=s*.166
    box((x,-.16,.235),(.057,.023,.097),S)
    box((x,-.176,.248),(.049,.015,.052),M)
    box((x,-.186,.239),(.026,.009,.013),D)
    box((s*.099,0,.344),(.044,.065,.026),S)
    for y in [-.12,.12]:box((s*.225,y,.14),(.045,.079,.203),R,.01)
route([(-.10,0,.348),(-.10,0,.412),(.10,0,.412),(.10,0,.348)],.017,D)
plate(-.057,-.154,.137,.137,.134,BIO)
plate(.078,-.154,.13,.105,.074,ID)
finish('sample_case')

for i,obj in enumerate(objects):
    obj.location=((i%5-2)*2.4,(i//5)*2.5,0)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.shading.color_type='TEXTURE'
            space.region_3d.view_distance=12
            space.region_3d.view_location=(0,1,.9)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'source'/'B3_Industrial.blend'))
