#!/usr/bin/env python3
"""封面样图 v2：每位歌手独立脸型/五官/发型/标志特征，Q版手绘三色。
陈奕迅：圆润宽脸+肉脸颊+短刺头+浓眉小眼微垂+宽鼻+咧嘴露齿笑+胡茬点
张学友：长脸+高颧骨+大背头侧分+深眼窝浓眉+大鼻子+法令纹+长下巴
张国荣：鹅蛋脸+丹凤眼上挑+柳叶眉+挺直鼻+唇形分明+蓬松中分波浪发+耳钉
薛之谦：瘦长脸尖下巴+斜刘海盖额+平直眉+薄唇+无眼镜
汤令山：圆脸+卷发蓬头+圆框眼镜+络腮胡茬
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFont

S=3; W=900
BG=(250,246,238); INK=(26,24,22); ORANGE=(242,118,34)
OUT=os.path.expanduser("~/workspace/your_files/mingnianjinri/covers2")
SERIF="/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"
SANS="/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
def P(x,y): return (x*S,y*S)
def box(a,b,c,d): return [a*S,b*S,c*S,d*S]

class C:
    def __init__(self,seed):
        self.img=Image.new("RGB",(W*S,W*S),BG); self.d=ImageDraw.Draw(self.img)
        self.rng=random.Random(seed)
    def wob(self,pts,width=7,fill=INK,jitter=2.0):
        out=[]
        for i in range(len(pts)-1):
            (x0,y0),(x1,y1)=pts[i],pts[i+1]
            n=max(2,int(math.hypot(x1-x0,y1-y0)/24))
            for j in range(n):
                t=j/n; out.append(P(x0+(x1-x0)*t+self.rng.uniform(-jitter,jitter),
                                    y0+(y1-y0)*t+self.rng.uniform(-jitter,jitter)))
        out.append(P(*pts[-1]))
        self.d.line(out,fill=fill,width=width*S,joint="curve")
        for p in (out[0],out[-1]):
            r=width*S/2; self.d.ellipse([p[0]-r,p[1]-r,p[0]+r,p[1]+r],fill=fill)
    def curve(self,p0,p1,p2,width=7,fill=INK):
        pts=[]
        for i in range(25):
            t=i/24; pts.append(((1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0],
                                 (1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]))
        self.wob(pts,width,fill,1.3)
    def poly(self,pts,fill,outline=None,width=7):
        self.d.polygon([P(*p) for p in pts],fill=fill)
        if outline: self.wob(pts+[pts[0]],width,outline)
    def ell(self,a,b,c,d,fill,outline=None,width=7):
        self.d.ellipse(box(a,b,c,d),fill=fill,outline=outline,width=width*S if outline else 1)
    def arc(self,a,b,c,d,s,e,width=7,fill=INK):
        self.d.arc(box(a,b,c,d),s,e,fill=fill,width=width*S)
    def star(self,x,y,r,fill):
        pts=[]
        for i in range(10):
            ang=-math.pi/2+i*math.pi/5; rad=r if i%2==0 else r*0.45
            pts.append((x+rad*math.cos(ang),y+rad*math.sin(ang)))
        self.poly(pts,fill,INK,5)

    # ---- 脸型：参数化轮廓 ----
    def face(self,cx,top,half_w,chin_y,chin_half,cheek_y,cheek_w):
        cy=(top+chin_y)/2; ry=(chin_y-top)/2; hw=cheek_w*0.94
        taper=max(0.0,1-chin_half/cheek_w)*0.88
        pts=[]
        for i in range(72):
            ang=2*math.pi*i/72; sn=math.sin(ang); cs=math.cos(ang)
            scale=1-taper*(max(0.0,sn)**1.6)
            pts.append((cx+hw*cs*scale, cy+ry*sn))
        self.poly(pts,BG)
        self.wob(pts+[pts[0]],9,jitter=1.0)
        return pts

    def body(self,cx,style):
        # 腿鞋
        self.wob([(cx-50,744),(cx-56,806)],9); self.wob([(cx+50,744),(cx+60,806)],9)
        self.poly([(cx-94,806),(cx-32,806),(cx-28,826),(cx-98,826)],INK)
        self.poly([(cx+36,806),(cx+100,806),(cx+106,826),(cx+34,826)],INK)
        if style=="suit":  # 西装黑领
            self.poly([(cx-116,566),(cx-130,748),(cx+130,748),(cx+116,566),(cx+54,532),(cx-54,532)],BG,INK,8)
            self.poly([(cx-54,532),(cx,640),(cx-18,748),(cx-72,748),(cx-84,580)],INK)
            self.poly([(cx+54,532),(cx,640),(cx+18,748),(cx+72,748),(cx+84,580)],INK)
            self.poly([(cx-14,566),(cx+14,566),(cx+8,650),(cx-8,650)],ORANGE)  # 橙领带
        elif style=="turtleneck":
            self.poly([(cx-116,566),(cx-130,748),(cx+130,748),(cx+116,566),(cx+54,532),(cx-54,532)],INK,INK,8)
            self.wob([(cx-54,548),(cx+54,548)],6,BG)
            self.ell(cx-8,620,cx+8,636,ORANGE)
        else:  # casual 衬衫
            self.poly([(cx-118,566),(cx-132,748),(cx+132,748),(cx+118,566),(cx+56,532),(cx-56,532)],BG,INK,8)
            self.wob([(cx-56,532),(cx,584),(cx+56,532)],6)
            self.wob([(cx,584),(cx,748)],5)
            self.ell(cx-7,624,cx+7,638,ORANGE); self.ell(cx-7,676,cx+7,690,INK)

    def arms(self,cx,pose):
        if pose=="mic":
            self.wob([(cx-116,582),(cx-194,662),(cx-180,724)],13); self.ell(cx-198,716,cx-162,752,BG,INK,6)
            self.wob([(cx+116,582),(cx+204,522),(cx+216,454)],13); self.ell(cx+198,436,cx+234,472,BG,INK,6)
        elif pose=="wave":
            self.wob([(cx-116,582),(cx-210,502),(cx-224,422)],13); self.ell(cx-242,394,cx-206,430,BG,INK,6)
            for dx in (-16,0,16): self.wob([(cx-224+dx,398),(cx-230+dx*1.4,364)],6)
            self.wob([(cx+116,582),(cx+190,664),(cx+178,728)],13); self.ell(cx+160,720,cx+196,756,BG,INK,6)
        elif pose=="hold":
            self.wob([(cx-116,582),(cx-148,676),(cx-62,706)],13)
            self.wob([(cx+116,582),(cx+148,676),(cx+62,706)],13)
            self.ell(cx-82,688,cx-46,724,BG,INK,6); self.ell(cx+46,688,cx+82,724,BG,INK,6)
        elif pose=="point":
            self.wob([(cx-116,582),(cx-192,662),(cx-178,726)],13); self.ell(cx-196,718,cx-160,754,BG,INK,6)
            self.wob([(cx+116,582),(cx+208,488),(cx+236,400)],13); self.ell(cx+218,382,cx+254,418,BG,INK,6)
            self.wob([(cx+240,386),(cx+250,346)],6)
        else:
            self.wob([(cx-116,582),(cx-166,668),(cx-90,700)],13)
            self.wob([(cx+116,582),(cx+174,640),(cx+126,692)],13)

    def prop(self,name,cx):
        if name=="mic":
            self.wob([(cx+220,450),(cx+250,374)],13); self.ell(cx+202,284,cx+300,394,INK)
            for i in range(3): self.wob([(cx+218,314+i*22),(cx+284,304+i*22)],4,BG)
            self.ell(cx+242,332,cx+262,352,ORANGE)
        elif name=="grapes":
            for row,n in enumerate((3,4,3,2,1)):
                for i in range(n):
                    x=cx-(n-1)*24+i*48; y=636+row*40
                    self.ell(x-23,y-23,x+23,y+23,ORANGE,INK,5)
            self.curve((cx,612),(cx+16,584),(cx+44,580),7)
            self.poly([(cx+40,582),(cx+92,560),(cx+84,604),(cx+46,606)],INK)
        elif name=="rose":
            self.wob([(cx-184,720),(cx-230,616)],8)
            for dx,dy in ((-30,-18),(30,-18),(-34,16),(34,16),(0,-36),(0,30)):
                self.ell(cx-230+dx-30,566+dy-30,cx-230+dx+30,566+dy+30,ORANGE,INK,6)
            self.ell(cx-260,536,cx-200,596,ORANGE,INK,6); self.arc(cx-246,550,cx-214,582,0,300,5)
            self.poly([(cx-204,668),(cx-152,644),(cx-168,694)],INK)
        elif name=="star":
            self.star(cx+290,300,40,ORANGE); self.star(cx-284,356,24,INK); self.star(cx+314,430,20,INK)
        elif name=="guitar":
            self.ell(cx-166,596,cx+52,792,BG,INK,8); self.ell(cx-90,648,cx-22,716,INK)
            self.ell(cx-64,674,cx-48,690,ORANGE)
            self.poly([(cx+18,640),(cx+194,520),(cx+222,556),(cx+52,682)],INK)
            for i in range(3): self.wob([(cx+30+i*8,648-i*4),(cx+196+i*6,534+i*8)],3,BG)
            self.ell(cx-102,688,cx-66,724,BG,INK,6); self.ell(cx+110,676,cx+146,712,BG,INK,6)
        elif name=="moon":
            self.ell(cx+206,262,cx+338,394,ORANGE,INK,6); self.ell(cx+248,248,cx+372,380,BG)
            self.arc(cx+206,262,cx+338,394,62,298,6); self.star(cx-290,300,22,INK)

    # ---- 每位歌手 ----
    def eason(self,cx=450):
        self.body(cx,"casual"); self.arms(cx,"mic")
        self.arc(cx-190,402,cx-128,472,90,270,7); self.arc(cx+128,402,cx+190,472,270,90,7)
        self.face(cx,258,166,556,78,452,198)  # 圆润宽脸肉脸颊
        # 短刺头：顶部短刺+两侧剃短
        pts=[(cx-172,392),(cx-176,318),(cx-140,344),(cx-132,292),(cx-92,316),(cx-74,274),
             (cx-34,302),(cx-14,266),(cx+22,296),(cx+52,268),(cx+78,302),(cx+116,280),
             (cx+132,320),(cx+164,290),(cx+172,392),(cx+138,352),(cx+104,330),(cx+66,354),(cx+28,334),(cx-14,356),(cx-54,336),(cx-96,356),(cx-134,338)]
        self.poly(pts,INK)
        # 浓眉、小眼微垂（眼尾下垂）
        self.curve((cx-102,392),(cx-66,378),(cx-30,390),11)
        self.curve((cx+30,390),(cx+66,378),(cx+102,392),11)
        for ex,sgn in ((cx-66,-1),(cx+66,1)):
            self.ell(ex-20,404,ex+20,432,INK); self.ell(ex+2,408,ex+12,418,BG)
            self.curve((ex-24,402),(ex,394),(ex+26,408),6)  # 上眼皮垂
        # 宽鼻
        self.curve((cx-4,438),(cx-16,466),(cx-22,476),6)
        self.curve((cx-22,476),(cx,488),(cx+24,476),6)
        self.ell(cx-20,470,cx-8,480,INK); self.ell(cx+10,470,cx+22,480,INK)
        # 咧嘴露齿大笑
        self.poly([(cx-56,490),(cx+56,490),(cx+42,524),(cx+18,540),(cx-18,540),(cx-42,524)],INK,INK,7)
        self.poly([(cx-56,490),(cx+56,490),(cx+50,510),(cx-50,510)],BG)
        for dx in (-28,0,28): self.wob([(cx+dx,492),(cx+dx,508)],3)
        self.curve((cx-72,478),(cx-62,492),(cx-58,494),6); self.curve((cx+72,478),(cx+62,492),(cx+58,494),6)
        # 胡茬点（下巴脸颊）
        for i in range(46):
            x=cx+self.rng.uniform(-104,104); y=self.rng.uniform(500,548)
            if abs(x-cx)<62 and y<538: continue
            self.ell(x-3,y-3,x+3,y+3,INK)
        for bx in (cx-142,cx+116):
            for i in range(3): self.wob([(bx+i*12,466),(bx+8+i*12,450)],5,ORANGE)
        self.prop("mic",cx)

    def eason_grapes(self,cx=450):
        self.body(cx,"casual"); self.arms(cx,"hold")
        self.arc(cx-190,402,cx-128,472,90,270,7); self.arc(cx+128,402,cx+190,472,270,90,7)
        self.face(cx,258,166,556,78,452,198)
        pts=[(cx-172,392),(cx-176,318),(cx-140,344),(cx-132,292),(cx-92,316),(cx-74,274),
             (cx-34,302),(cx-14,266),(cx+22,296),(cx+52,268),(cx+78,302),(cx+116,280),
             (cx+132,320),(cx+164,290),(cx+172,392),(cx+138,352),(cx+104,330),(cx+66,354),(cx+28,334),(cx-14,356),(cx-54,336),(cx-96,356),(cx-134,338)]
        self.poly(pts,INK)
        self.curve((cx-102,392),(cx-66,378),(cx-30,390),11)
        self.curve((cx+30,390),(cx+66,378),(cx+102,392),11)
        for ex in (cx-66,cx+66):
            self.ell(ex-20,404,ex+20,432,INK); self.ell(ex+2,408,ex+12,418,BG)
            self.curve((ex-24,402),(ex,394),(ex+26,408),6)
        self.curve((cx-4,438),(cx-16,466),(cx-22,476),6)
        self.curve((cx-22,476),(cx,488),(cx+24,476),6)
        self.poly([(cx-56,490),(cx+56,490),(cx+42,524),(cx+18,540),(cx-18,540),(cx-42,524)],INK,INK,7)
        self.poly([(cx-56,490),(cx+56,490),(cx+50,510),(cx-50,510)],BG)
        for dx in (-28,0,28): self.wob([(cx+dx,492),(cx+dx,508)],3)
        for i in range(40):
            x=cx+self.rng.uniform(-104,104); y=self.rng.uniform(500,548)
            if abs(x-cx)<62 and y<538: continue
            self.ell(x-3,y-3,x+3,y+3,INK)
        self.prop("grapes",cx)

    def jacky(self,cx=450):
        self.body(cx,"suit"); self.arms(cx,"wave")
        self.arc(cx-190,402,cx-128,472,90,270,7); self.arc(cx+128,402,cx+190,472,270,90,7)
        self.face(cx,248,144,572,52,430,166)  # 长脸高颧骨长下巴
        # 大背头侧分：高额头露出发际线
        pts=[(cx-150,400),(cx-162,296),(cx-122,220),(cx-36,192),(cx+66,198),(cx+140,244),
             (cx+150,400),(cx+122,330),(cx+84,306),(cx+30,322),(cx-28,306),(cx-84,324),(cx-122,340)]
        self.poly(pts,INK)
        self.curve((cx-104,272),(cx-6,240),(cx+104,268),5,BG)   # 侧分白线
        self.curve((cx-116,300),(cx-10,268),(cx+112,296),4,BG)  # 梳痕
        self.curve((cx-128,262),(cx-20,224),(cx+96,248),4,BG)
        self.curve((cx-96,330),(cx+2,302),(cx+100,326),4,BG)
        # 深眼窝+浓眉压眼
        self.curve((cx-98,384),(cx-62,368),(cx-26,382),12)
        self.curve((cx+26,382),(cx+62,368),(cx+98,384),12)
        for ex in (cx-62,cx+62):
            self.arc(ex-30,392,ex+30,428,180,360,6)  # 眼窝线
            self.ell(ex-16,402,ex+16,434,INK); self.ell(ex+2,406,ex+11,415,BG)
        # 大鼻子（标志）
        self.curve((cx-8,430),(cx-20,470),(cx-30,488),7)
        self.curve((cx+10,430),(cx+22,470),(cx+32,488),7)
        self.curve((cx-32,488),(cx,504),(cx+34,488),7)
        self.ell(cx-26,484,cx-12,496,INK); self.ell(cx+14,484,cx+28,496,INK)
        # 法令纹+嘴
        self.curve((cx-44,486),(cx-58,512),(cx-50,534),5)
        self.curve((cx+44,486),(cx+58,512),(cx+50,534),5)
        self.arc(cx-40,500,cx+40,552,15,165,8)
        self.curve((cx-30,556),(cx,564),(cx+30,556),5)  # 下巴线
        self.prop("rose",cx)

    def leslie(self,cx=450):
        self.body(cx,"turtleneck"); self.arms(cx,"point")
        self.arc(cx-190,402,cx-128,472,90,270,7); self.arc(cx+128,402,cx+190,472,270,90,7)
        self.ell(cx+146,452,cx+160,466,ORANGE)  # 橙耳钉
        self.face(cx,254,148,562,58,440,170)  # 鹅蛋脸
        # 蓬松中分波浪发，垂到脸侧
        pts=[]
        for i in range(41):
            t=i/40; ang=math.pi*(1-t); r=176+18*math.sin(t*math.pi*7)
            pts.append((cx+r*math.cos(ang),428-202*math.sin(ang)+30*t))
        pts+=[(cx+152,462),(cx+126,488),(cx+138,424),(cx+112,390),(cx+80,352),(cx+40,368),(cx+6,344),
              (cx-30,368),(cx-72,350),(cx-110,386),(cx-134,430),(cx-122,490),(cx-148,460)]
        self.poly(pts,INK)
        self.curve((cx,268),(cx+4,318),(cx+6,356),5,BG)  # 中分线
        self.curve((cx-128,330),(cx-96,300),(cx-52,292),4,BG)
        self.curve((cx+52,292),(cx+98,302),(cx+128,336),4,BG)
        self.curve((cx-140,404),(cx-118,438),(cx-126,474),4,BG)
        self.curve((cx+140,404),(cx+120,440),(cx+128,476),4,BG)
        # 柳叶眉+丹凤眼上挑
        self.curve((cx-100,396),(cx-64,378),(cx-28,390),7)
        self.curve((cx+28,390),(cx+64,378),(cx+100,396),7)
        for ex,sgn in ((cx-64,-1),(cx+64,1)):
            # 细长上挑眼形
            self.poly([(ex-28,418),(ex-6,406),(ex+26,410),(ex+30,416),(ex+6,426),(ex-20,426)],BG,INK,5)
            self.ell(ex-11,406,ex+11,428,INK); self.ell(ex+1,409,ex+9,417,BG)
            self.wob([(ex+sgn*28,410),(ex+sgn*42,400)],6)  # 眼尾上挑
        # 挺直鼻+唇形分明
        self.curve((cx-2,436),(cx-8,468),(cx-14,478),6)
        self.curve((cx-14,478),(cx+2,486),(cx+16,478),6)
        self.curve((cx-34,508),(cx-12,496),(cx,506),7)
        self.curve((cx,506),(cx+14,496),(cx+34,508),7)
        self.curve((cx-30,512),(cx,528),(cx+30,512),7)
        self.ell(cx-92,470,cx-84,478,INK)  # 脸颊小痣
        self.prop("star",cx)

    def joker(self,cx=450):
        self.body(cx,"casual"); self.arms(cx,"hold")
        self.arc(cx-190,402,cx-128,472,90,270,7); self.arc(cx+128,402,cx+190,472,270,90,7)
        self.face(cx,250,142,566,46,438,160)  # 瘦长脸尖下巴
        # 斜刘海盖额（标志），无眼镜
        pts=[(cx-150,416),(cx-158,306),(cx-106,234),(cx+34,216),(cx+134,250),(cx+150,388),
             (cx+124,318),(cx+84,352),(cx+40,330),(cx-6,366),(cx-52,342),(cx-96,386),(cx-126,362)]
        self.poly(pts,INK)
        # 平直眉（刘海下露出）
        self.wob([(cx-96,402),(cx-34,398)],9); self.wob([(cx+34,398),(cx+96,402)],9)
        for ex in (cx-64,cx+64):
            self.ell(ex-15,412,ex+15,442,INK); self.ell(ex+2,416,ex+11,425,BG)
            self.curve((ex-22,412),(ex,404),(ex+22,412),5)
        self.curve((cx-2,444),(cx-10,472),(cx-16,482),6)
        self.curve((cx-16,482),(cx+2,490),(cx+18,482),6)
        # 薄唇微笑
        self.curve((cx-36,510),(cx,524),(cx+36,510),7)
        self.wob([(cx-36,510),(cx+36,510)],4)
        self.prop("moon",cx)

    def gareth(self,cx=450):
        self.body(cx,"casual"); self.arms(cx,"guitar")
        self.arc(cx-190,402,cx-128,472,90,270,7); self.arc(cx+128,402,cx+190,472,270,90,7)
        self.face(cx,260,160,556,72,450,186)  # 圆脸
        # 卷发蓬头
        for i in range(15):
            ang=math.pi*i/14
            x=cx+156*math.cos(math.pi-ang); y=378-104*math.sin(ang); r=46
            self.ell(x-r,y-r,x+r,y+r,INK)
        self.poly([(cx-164,392),(cx-146,306),(cx+146,306),(cx+164,392),
                   (cx+108,348),(cx+38,366),(cx-38,350),(cx-110,366)],INK)
        self.curve((cx-96,398),(cx-62,386),(cx-28,396),9)
        self.curve((cx+28,396),(cx+62,386),(cx+96,398),9)
        for ex in (cx-62,cx+62):
            self.ell(ex-15,410,ex+15,440,INK); self.ell(ex+2,414,ex+11,423,BG)
        # 圆框眼镜
        for ex in (cx-62,cx+62): self.ell(ex-46,392,ex+46,458,None,INK,7)
        self.wob([(cx-16,416),(cx+16,416)],6)
        self.wob([(cx-108,412),(cx-152,404)],6); self.wob([(cx+108,412),(cx+152,404)],6)
        self.curve((cx-2,446),(cx-12,472),(cx-18,482),6)
        self.curve((cx-18,482),(cx+2,492),(cx+20,482),6)
        self.arc(cx-34,492,cx+34,540,15,165,7)
        # 络腮胡茬
        for i in range(60):
            x=cx+self.rng.uniform(-118,118); y=self.rng.uniform(492,552)
            if abs(x-cx)<40 and y<528: continue
            self.ell(x-3,y-3,x+3,y+3,INK)
        self.prop("guitar",cx)

    def title_block(self,album,english):
        size=92 if len(album)<=4 else (76 if len(album)<=6 else 60)
        font=ImageFont.truetype(SERIF,size*S)
        widths=[self.d.textlength(ch,font=font)/S for ch in album]
        total=sum(widths)+(len(album)-1)*8; x=450-total/2
        for i,ch in enumerate(album):
            layer=Image.new("RGBA",(int((widths[i]+30)*S),int((size+40)*S)),(0,0,0,0))
            ld=ImageDraw.Draw(layer)
            ld.text((15*S,8*S),ch,font=font,fill=INK+(255,),stroke_width=2*S,stroke_fill=INK+(255,))
            layer=layer.rotate(self.rng.uniform(-3.5,3.5),resample=Image.BICUBIC,expand=True)
            self.img.paste(layer,(int((x-15)*S),int((40+self.rng.uniform(-4,4))*S)),layer)
            x+=widths[i]+8
        efont=ImageFont.truetype(SANS,27*S)
        spaced=" ".join(list(english.upper().replace(" ","  ")))
        tw=self.d.textlength(spaced,font=efont)/S
        self.d.text(P(450-tw/2,40+size+24),spaced,font=efont,fill=INK)
        for dx in (-tw/2-34,tw/2+22):
            self.ell(450+dx,40+size+32,450+dx+12,40+size+44,ORANGE)
    def finish(self,path):
        self.wob([(96,836),(804,836)],11,jitter=1.6)
        self.img=self.img.resize((W,W),Image.LANCZOS); self.img.save(path); return path

SAMPLES=[
    ("01-eason-U87.png","U87","EASON CHAN","eason",11),
    ("02-eason-葡萄成熟时.png","葡萄成熟时","EASON CHAN","eason_grapes",12),
    ("03-jacky-吻别.png","吻别","JACKY CHEUNG","jacky",21),
    ("04-leslie-宠爱.png","宠爱","LESLIE CHEUNG","leslie",31),
    ("05-joker-绅士.png","绅士","JOKER XUE","joker",41),
    ("06-gareth-劲浪漫超温馨.png","劲浪漫超温馨","GARETH.T","gareth",51),
]
if __name__=="__main__":
    os.makedirs(OUT,exist_ok=True); paths=[]
    for fn,album,eng,who,seed in SAMPLES:
        c=C(seed); c.title_block(album,eng); getattr(c,who)()
        paths.append(c.finish(os.path.join(OUT,fn))); print(paths[-1])
    sheet=Image.new("RGB",(900*3,900*2),BG)
    for i,p in enumerate(paths): sheet.paste(Image.open(p),((i%3)*900,(i//3)*900))
    sheet=sheet.resize((1350,900),Image.LANCZOS)
    sheet.save(os.path.join(OUT,"00-样图总览.png")); print(os.path.join(OUT,"00-样图总览.png"))
