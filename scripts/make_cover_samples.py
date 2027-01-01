#!/usr/bin/env python3
"""Q版手绘涂鸦肖像专辑封面样图：严格三色（米白/黑/橙）、无边框贴纸悬浮、
专辑名头顶手写粗黑字 + 极小全大写英文名、底部粗黑横线。
发型/配饰按歌手区分，姿势/道具按专辑区分。后续 Swift Canvas 按同一参数体系套全部专辑。
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFont

S = 3                      # 超采样
W = 900
BG = (250, 246, 238)       # 米白
INK = (26, 24, 22)         # 黑
ORANGE = (242, 118, 34)    # 橙（只点关键符号）
OUT = os.path.expanduser("~/workspace/your_files/mingnianjinri/covers")
SERIF = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"
SANS = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"

def P(x, y): return (x * S, y * S)
def box(x0, y0, x1, y1): return [x0 * S, y0 * S, x1 * S, y1 * S]

class Cover:
    def __init__(self, seed):
        self.img = Image.new("RGB", (W * S, W * S), BG)
        self.d = ImageDraw.Draw(self.img)
        self.rng = random.Random(seed)

    def wobble(self, pts, width=7, fill=INK, jitter=2.2, close=False):
        """粗黑马克笔手抖线"""
        out = []
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 26))
            for j in range(n):
                t = j / n
                out.append(P(x0 + (x1 - x0) * t + self.rng.uniform(-jitter, jitter),
                             y0 + (y1 - y0) * t + self.rng.uniform(-jitter, jitter)))
        out.append(P(*pts[-1]))
        if close: out.append(out[0])
        self.d.line(out, fill=fill, width=width * S, joint="curve")
        for p in (out[0], out[-1]):
            r = width * S / 2
            self.d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=fill)

    def curve(self, p0, p1, p2, width=7, fill=INK):
        pts = []
        for i in range(25):
            t = i / 24
            x = (1-t)**2*p0[0] + 2*(1-t)*t*p1[0] + t*t*p2[0]
            y = (1-t)**2*p0[1] + 2*(1-t)*t*p1[1] + t*t*p2[1]
            pts.append((x, y))
        self.wobble(pts, width, fill, jitter=1.4)

    def poly(self, pts, fill, outline=None, width=7):
        self.d.polygon([P(*p) for p in pts], fill=fill)
        if outline: self.wobble(pts + [pts[0]], width, outline)

    def ellipse(self, x0, y0, x1, y1, fill, outline=None, width=7):
        self.d.ellipse(box(x0, y0, x1, y1), fill=fill,
                       outline=outline, width=width * S if outline else 1)

    def arc(self, x0, y0, x1, y1, a0, a1, width=7, fill=INK):
        self.d.arc(box(x0, y0, x1, y1), a0, a1, fill=fill, width=width * S)

    # ---------- 人物 ----------
    def person(self, hair, pose, prop, glasses=False, hat=False):
        cx = 450
        # 腿/鞋（底部横线之上）
        self.wobble([(cx-52, 742), (cx-58, 806)], 9)          # 左腿
        self.wobble([(cx+52, 742), (cx+62, 806)], 9)          # 右腿
        self.poly([(cx-96, 806), (cx-34, 806), (cx-30, 826), (cx-100, 826)], INK)   # 左鞋
        self.poly([(cx+38, 806), (cx+102, 806), (cx+108, 826), (cx+36, 826)], INK)  # 右鞋
        # 身体：白衣大面积留白，粗黑轮廓
        body = [(cx-118, 560), (cx-132, 748), (cx+132, 748), (cx+118, 560),
                (cx+58, 528), (cx-58, 528)]
        self.poly(body, BG, INK, 8)
        self.wobble([(cx-58, 528), (cx, 578), (cx+58, 528)], 6)   # 领口
        self.ellipse(cx-7, 612, cx+7, 626, ORANGE)                # 橙纽扣（关键点缀）
        self.ellipse(cx-7, 662, cx+7, 676, INK)
        # 手臂按姿势
        if pose == "mic":      # 右手举麦克风
            self.wobble([(cx-118, 578), (cx-196, 660), (cx-182, 724)],13)
            self.ellipse(cx-200, 716, cx-164, 752, BG, INK, 6)
            self.wobble([(cx+118, 578), (cx+206, 520), (cx+218, 452)],13)
            self.ellipse(cx+200, 434, cx+236, 470, BG, INK, 6)
        elif pose == "wave":   # 左手挥手
            self.wobble([(cx-118, 578), (cx-212, 500), (cx-226, 420)],13)
            self.ellipse(cx-244, 392, cx-208, 428, BG, INK, 6)
            for dx in (-16, 0, 16):
                self.wobble([(cx-226+dx, 396), (cx-232+dx*1.4, 362)], 6)
            self.wobble([(cx+118, 578), (cx+192, 664), (cx+180, 728)],13)
            self.ellipse(cx+162, 720, cx+198, 756, BG, INK, 6)
        elif pose == "hold":   # 双手捧物
            self.wobble([(cx-118, 578), (cx-150, 676), (cx-64, 706)],13)
            self.wobble([(cx+118, 578), (cx+150, 676), (cx+64, 706)],13)
            self.ellipse(cx-84, 688, cx-48, 724, BG, INK, 6)
            self.ellipse(cx+48, 688, cx+84, 724, BG, INK, 6)
        elif pose == "point":  # 右手指向天空
            self.wobble([(cx-118, 578), (cx-194, 662), (cx-180, 726)],13)
            self.ellipse(cx-198, 718, cx-162, 754, BG, INK, 6)
            self.wobble([(cx+118, 578), (cx+210, 486), (cx+238, 398)],13)
            self.ellipse(cx+220, 380, cx+256, 416, BG, INK, 6)
            self.wobble([(cx+242, 384), (cx+252, 344)], 6)
        else:                  # guitar 抱吉他
            self.wobble([(cx-118, 578), (cx-168, 668), (cx-92, 700)],13)
            self.wobble([(cx+118, 578), (cx+176, 640), (cx+128, 692)],13)

        # 头：大头圆脸
        self.ellipse(cx-196, 402, cx-152, 462, BG, INK, 7)   # 左耳
        self.ellipse(cx+152, 402, cx+196, 462, BG, INK, 7)   # 右耳
        self.ellipse(cx-168, 252, cx+168, 548, BG, INK, 9)   # 脸
        self.draw_hair(hair, cx)
        if hat:
            self.poly([(cx-196, 318), (cx+196, 318), (cx+150, 286), (cx-150, 286)], INK)
            self.poly([(cx-128, 288), (cx-104, 196), (cx+104, 196), (cx+128, 288)], INK)
            self.wobble([(cx-116, 262), (cx+116, 262)], 10, ORANGE)  # 橙帽带
        # 五官：圆黑眼睛、小嘴微笑、无阴影
        for ex in (cx-66, cx+66):
            self.ellipse(ex-17, 398, ex+17, 438, INK)
            self.ellipse(ex+3, 404, ex+13, 414, BG)          # 眼睛高光（米白）
        self.curve((cx-96, 382), (cx-66, 368), (cx-36, 380), 7)   # 左眉
        self.curve((cx+36, 380), (cx+66, 368), (cx+96, 382), 7)   # 右眉
        self.curve((cx+2, 438), (cx+12, 456), (cx, 466), 5)       # 鼻子
        self.arc(cx-34, 452, cx+34, 502, 15, 165, 7)              # 微笑小嘴
        # 腮红只用橙色小斜线（关键点缀，不大面积）
        for bx in (cx-118, cx+92):
            for i in range(3):
                self.wobble([(bx+i*12, 462), (bx+8+i*12, 446)], 5, ORANGE)
        if glasses:
            for ex in (cx-66, cx+66):
                self.ellipse(ex-44, 386, ex+44, 452, None, INK, 7)
            self.wobble([(cx-22, 408), (cx+22, 408)], 6)
            self.wobble([(cx-110, 404), (cx-158, 396)], 6)
            self.wobble([(cx+110, 404), (cx+158, 396)], 6)
        self.draw_prop(prop, cx)

    def draw_hair(self, hair, cx):
        """发型大块纯黑，保留歌手特征"""
        if hair == "spiky":        # 陈奕迅：短刺头
            pts = [(cx-168, 360), (cx-172, 292), (cx-128, 318), (cx-118, 252),
                   (cx-72, 292), (cx-48, 232), (cx-8, 282), (cx+26, 228),
                   (cx+58, 284), (cx+102, 240), (cx+122, 300), (cx+158, 272),
                   (cx+168, 360), (cx+120, 322), (cx+60, 338), (cx, 326),
                   (cx-60, 340), (cx-120, 324)]
            self.poly(pts, INK)
        elif hair == "slick":      # 张学友：大背头侧分
            pts = [(cx-168, 372), (cx-176, 300), (cx-120, 238), (cx-20, 214),
                   (cx+96, 228), (cx+162, 282), (cx+168, 372), (cx+128, 316),
                   (cx+40, 292), (cx-70, 300), (cx-138, 330)]
            self.poly(pts, INK)
            self.curve((cx-120, 268), (cx-10, 238), (cx+110, 262), 5, BG)  # 分界白线
        elif hair == "wavy":       # 张国荣：蓬松波浪中长发
            pts = []
            for i in range(41):
                t = i / 40
                ang = math.pi * (1 - t)
                r = 182 + 16 * math.sin(t * math.pi * 7)
                pts.append((cx + r * math.cos(ang), 420 - 196 * math.sin(ang) + 26 * t))
            pts += [(cx+150, 452), (cx+116, 380), (cx+70, 352), (cx+18, 368),
                    (cx-34, 350), (cx-88, 368), (cx-128, 340), (cx-152, 448)]
            self.poly(pts, INK)
        elif hair == "curly":      # 汤令山：卷发蓬头
            for i in range(14):
                ang = math.pi * i / 13
                x = cx - 158 * math.cos(ang) * -1
                x = cx + 158 * math.cos(math.pi - ang)
                y = 372 - 96 * math.sin(ang)
                r = 44
                self.ellipse(x-r, y-r, x+r, y+r, INK)
            self.poly([(cx-168, 380), (cx-150, 300), (cx+150, 300), (cx+168, 380),
                       (cx+110, 338), (cx+40, 356), (cx-40, 340), (cx-112, 356)], INK)
        elif hair == "fringe":     # 薛之谦/周兴哲：刘海
            pts = [(cx-168, 386), (cx-174, 300), (cx-110, 232), (cx+30, 216),
                   (cx+140, 252), (cx+168, 330), (cx+168, 386), (cx+132, 330),
                   (cx+88, 362), (cx+44, 328), (cx, 360), (cx-48, 330),
                   (cx-94, 362), (cx-134, 332)]
            self.poly(pts, INK)
        elif hair == "buzz":       # 李荣浩：寸头小眼睛
            self.arc(cx-168, 252, cx+168, 548, 180, 360, 26)
            self.poly([(cx-168, 400), (cx-160, 292), (cx-80, 246), (cx+80, 246),
                       (cx+160, 292), (cx+168, 400), (cx+120, 330), (cx, 314),
                       (cx-120, 330)], INK)
        else:                      # 郑中基/张杰/丁世光：自然短发
            pts = [(cx-168, 374), (cx-170, 296), (cx-104, 234), (cx+44, 222),
                   (cx+146, 262), (cx+168, 374), (cx+124, 322), (cx+48, 306),
                   (cx-44, 316), (cx-124, 330)]
            self.poly(pts, INK)

    def draw_prop(self, prop, cx):
        if prop == "mic":
            self.wobble([(cx+222, 448), (cx+252, 372)], 13)
            self.ellipse(cx+204, 282, cx+302, 392, INK)
            for i in range(3):
                self.wobble([(cx+220, 312+i*22), (cx+286, 302+i*22)], 4, BG)
            self.ellipse(cx+244, 330, cx+264, 350, ORANGE)   # 橙麦标
        elif prop == "grapes":     # 葡萄成熟时：橙葡萄串
            for row, n in enumerate((3, 4, 3, 2, 1)):
                for i in range(n):
                    x = cx - (n-1)*24 + i*48
                    y = 636 + row*40
                    self.ellipse(x-23, y-23, x+23, y+23, ORANGE, INK, 5)
            self.curve((cx, 612), (cx+16, 584), (cx+44, 580), 7)
            self.poly([(cx+40, 582), (cx+92, 560), (cx+84, 604), (cx+46, 606)], INK)
        elif prop == "rose":       # 吻别：橙玫瑰
            self.wobble([(cx-186, 720), (cx-232, 616)], 8)
            for dx, dy in ((-30,-18),(30,-18),(-34,16),(34,16),(0,-36),(0,30)):
                self.ellipse(cx-232+dx-30, 566+dy-30, cx-232+dx+30, 566+dy+30, ORANGE, INK, 6)
            self.ellipse(cx-262, 536, cx-202, 596, ORANGE, INK, 6)
            self.arc(cx-248, 550, cx-216, 582, 0, 300, 5)
            self.poly([(cx-206, 668), (cx-154, 644), (cx-170, 694)], INK)
        elif prop == "star":       # 指向星星
            self.star(cx+292, 300, 40, ORANGE)
            self.star(cx-286, 356, 24, INK)
            self.star(cx+316, 430, 20, INK)
        elif prop == "guitar":
            self.ellipse(cx-168, 596, cx+52, 792, BG, INK, 8)
            self.ellipse(cx-92, 648, cx-24, 716, INK)
            self.ellipse(cx-66, 674, cx-50, 690, ORANGE)
            self.poly([(cx+18, 640), (cx+196, 520), (cx+224, 556), (cx+52, 682)], INK)
            for i in range(3):
                self.wobble([(cx+30+i*8, 648-i*4), (cx+198+i*6, 534+i*8)], 3, BG)
            self.ellipse(cx-104, 688, cx-68, 724, BG, INK, 6)
            self.ellipse(cx+112, 676, cx+148, 712, BG, INK, 6)
        elif prop == "moon":       # 月亮
            self.ellipse(cx+206, 262, cx+338, 394, ORANGE, INK, 6)
            self.ellipse(cx+248, 248, cx+372, 380, BG)
            self.arc(cx+206, 262, cx+338, 394, 62, 298, 6)
            self.star(cx-292, 300, 22, INK)

    def star(self, x, y, r, fill):
        pts = []
        for i in range(10):
            ang = -math.pi/2 + i * math.pi/5
            rad = r if i % 2 == 0 else r * 0.45
            pts.append((x + rad*math.cos(ang), y + rad*math.sin(ang)))
        self.poly(pts, fill, INK, 5)

    # ---------- 文字与底线 ----------
    def title_block(self, album, english):
        # 专辑名：头顶手写粗黑字（逐字微旋转/错位）
        size = 92 if len(album) <= 4 else (76 if len(album) <= 6 else 60)
        font = ImageFont.truetype(SERIF, size * S)
        widths = [self.d.textlength(ch, font=font) / S for ch in album]
        total = sum(widths) + (len(album) - 1) * 8
        x = 450 - total / 2
        for i, ch in enumerate(album):
            layer = Image.new("RGBA", (int((widths[i]+30)*S), int((size+40)*S)), (0,0,0,0))
            ld = ImageDraw.Draw(layer)
            ld.text((15*S, 8*S), ch, font=font, fill=INK + (255,),
                    stroke_width=2*S, stroke_fill=INK + (255,))
            layer = layer.rotate(self.rng.uniform(-3.5, 3.5), resample=Image.BICUBIC, expand=True)
            self.img.paste(layer, (int((x-15)*S), int((44 + self.rng.uniform(-4, 4))*S)), layer)
            x += widths[i] + 8
        # 下方极小全大写歌手英文名，字距拉开
        efont = ImageFont.truetype(SANS, 27 * S)
        spaced = " ".join(list(english.upper().replace(" ", "  ")))
        tw = self.d.textlength(spaced, font=efont) / S
        self.d.text(P(450 - tw/2, 44 + size + 26), spaced, font=efont, fill=INK)
        # 两侧小橙点
        for dx in (-tw/2 - 34, tw/2 + 22):
            self.ellipse(450+dx, 44+size+34, 450+dx+12, 44+size+46, ORANGE)

    def finish(self, path):
        # 底部粗黑横线（地面）
        self.wobble([(96, 836), (804, 836)], 11, jitter=1.6)
        self.img = self.img.resize((W, W), Image.LANCZOS)
        self.img.save(path)
        return path

SAMPLES = [
    # 文件名, 专辑, 英文名, 发型, 姿势, 道具, 眼镜, 帽子, 种子
    ("01-eason-U87.png",        "U87",     "EASON CHAN",   "spiky",  "mic",   "mic",    False, False, 11),
    ("02-eason-葡萄成熟时.png",  "葡萄成熟时", "EASON CHAN",   "spiky",  "hold",  "grapes", False, False, 12),
    ("03-jacky-吻别.png",       "吻别",     "JACKY CHEUNG", "slick",  "wave",  "rose",   False, False, 21),
    ("04-leslie-宠爱.png",      "宠爱",     "LESLIE CHEUNG","wavy",   "point", "star",   False, True,  31),
    ("05-joker-绅士.png",       "绅士",     "JOKER XUE",    "fringe", "hold",  "moon",   True,  False, 41),
    ("06-gareth-劲浪漫超温馨.png","劲浪漫超温馨", "GARETH.T",     "curly",  "guitar","guitar", True,  False, 51),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    paths = []
    for fn, album, eng, hair, pose, prop, glasses, hat, seed in SAMPLES:
        c = Cover(seed)
        c.title_block(album, eng)
        c.person(hair, pose, prop, glasses, hat)
        paths.append(c.finish(os.path.join(OUT, fn)))
        print(paths[-1])
    # 拼一张总览图方便一眼看
    sheet = Image.new("RGB", (900*3, 900*2), BG)
    for i, p in enumerate(paths):
        sheet.paste(Image.open(p), ((i % 3) * 900, (i // 3) * 900))
    sheet = sheet.resize((1350, 900), Image.LANCZOS)
    sheet.save(os.path.join(OUT, "00-样图总览.png"))
    print(os.path.join(OUT, "00-样图总览.png"))
