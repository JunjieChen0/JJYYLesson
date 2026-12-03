"""Regenerates assets/maps/campus_vector_data.json from the official campus maps.

Coordinates are pixel coordinates of the official images so markers line up
with the printed maps:
  * Nanjing  : assets/maps/campus_nanjing.jpg  (2023 flat campus map, 1280x1664)
  * Jiangyin : assets/maps/campus_jiangyin.jpg (illustrated campus map, 1500x942)

Nanjing geometry is extracted by legend colour (orange = teaching, yellow =
student living, blue = sports/culture, pink = services, gray = residential,
green = lawns, cyan = water, dark gray = roads). Jiangyin is an illustration,
so its buildings/roads/lawns are hand traced below and only water is extracted.

Usage (from the project root, needs `pip install opencv-python numpy`):
    python tool/campus_map/build_campus_map.py
"""

import json
import os

import cv2
import numpy as np

from campus_pois import JIANGYIN_POIS, NANJING_POIS

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
ASSETS = os.path.join(ROOT, 'assets', 'maps')

# ---------------------------------------------------------------------------
# Shared helpers
# ---------------------------------------------------------------------------


def classify(img, palette):
    names = list(palette)
    swatch = np.array([palette[n][::-1] for n in names], np.uint8).reshape(-1, 1, 3)
    swatch_lab = cv2.cvtColor(swatch, cv2.COLOR_BGR2LAB).reshape(-1, 3).astype(np.float32)
    lab = cv2.cvtColor(cv2.GaussianBlur(img, (3, 3), 0), cv2.COLOR_BGR2LAB)
    lab = lab.reshape(-1, 3).astype(np.float32)
    dist = ((lab[:, None, :] - swatch_lab[None]) ** 2).sum(-1)
    return names, dist.argmin(1).reshape(img.shape[:2])


def contour_polys(mask, *, min_area, eps, close=0, open_=0, rings=False,
                  drop_icons=False, min_thickness=0.0, min_fill=0.6):
    mask = mask.copy()
    if close:
        mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((close, close), np.uint8))
    if open_:
        mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, np.ones((open_, open_), np.uint8))
    mode = cv2.RETR_CCOMP if rings else cv2.RETR_EXTERNAL
    contours, _ = cv2.findContours(mask, mode, cv2.CHAIN_APPROX_NONE)
    out = []
    for c in contours:
        area = cv2.contourArea(c)
        if area < min_area:
            continue
        if drop_icons and area < 420:
            perim = cv2.arcLength(c, True)
            if 4 * np.pi * area / (perim * perim + 1e-6) > 0.80:
                continue  # round parking / bus / supermarket icons only
        if min_thickness and min(cv2.minAreaRect(c)[1]) < min_thickness:
            continue  # thin anti-aliased edges and the fitness-trail line
        if not rings:
            filled = np.zeros_like(mask)
            cv2.drawContours(filled, [c], -1, 255, -1)
            inside = cv2.countNonZero(filled)
            if cv2.countNonZero(cv2.bitwise_and(filled, mask)) / max(inside, 1) < min_fill:
                continue  # hollow rings around blocks
        approx = cv2.approxPolyDP(c, eps, True).reshape(-1, 2)
        if len(approx) < 3:
            continue
        out.append([[int(x), int(y)] for x, y in approx])
    return out


def rect(x0, y0, x1, y1):
    return [[x0, y0], [x1, y0], [x1, y1], [x0, y1]]


def polygon_center(pts):
    arr = np.array(pts, np.float32)
    m = cv2.moments(arr)
    if abs(m['m00']) < 1e-6:
        return [float(arr[:, 0].mean()), float(arr[:, 1].mean())]
    return [m['m10'] / m['m00'], m['m01'] / m['m00']]


def point_in(pts, x, y):
    return cv2.pointPolygonTest(np.array(pts, np.float32), (float(x), float(y)), True)


LINKABLE = {'academic', 'dining', 'dorm', 'sports', 'service'}


def link_buildings(buildings, pois, max_gap=10.0):
    """Assigns every linkable POI to the building polygon under (or nearest to) it."""
    for poi in pois:
        if poi['category'] not in LINKABLE or poi.get('noLink'):
            continue
        best, best_d = None, -max_gap
        for b in buildings:
            d = point_in(b['pts'], poi['x'], poi['y'])
            if d > best_d:
                best, best_d = b, d
        if best is not None and best.get('poiId') is None:
            best['poiId'] = poi['id']
            best['name'] = poi['name']
            best['category'] = poi['category']


def finalize_pois(pois):
    out = []
    for p in pois:
        seen = set()
        aliases = []
        for a in p.get('aliases', []):
            if a and a != p['name'] and a not in seen:
                seen.add(a)
                aliases.append(a)
        out.append({
            'id': p['id'],
            'name': p['name'],
            'aliases': aliases,
            'category': p['category'],
            'importance': p.get('importance', 2),
            'x': round(float(p['x']), 1),
            'y': round(float(p['y']), 1),
            'desc': p.get('desc', ''),
        })
    return out


# ---------------------------------------------------------------------------
# Nanjing (flat legend-coloured map)
# ---------------------------------------------------------------------------

NJ_PALETTE = {
    'bg': (45, 89, 101), 'ground': (225, 217, 230), 'road': (123, 121, 124),
    'resi': (177, 181, 178), 'grass': (152, 199, 172), 'lake': (170, 218, 212),
    'pink': (239, 188, 203), 'orange': (204, 112, 24), 'yellow': (208, 182, 41),
    'blue': (41, 138, 165), 'white': (245, 245, 245), 'red': (215, 45, 55),
}

# Title, QR code, legend, motto and stray labels printed on the background.
NJ_EXCLUDE = [(880, 140, 1180, 520), (1080, 960, 1235, 1150), (90, 1270, 260, 1560),
              (660, 1500, 1280, 1664), (0, 0, 130, 60), (600, 150, 760, 185)]

BUILDING_CLASSES = {'orange': 'academic', 'yellow': 'dorm', 'blue': 'sports', 'pink': 'service'}

# Corridors that join separately named buildings into one blob on the printed
# map; cutting them lets each building highlight on its own.
NJ_CUTS = [
    ((492, 1058), (522, 1058)),  # 图书馆 | 逸夫教学楼
    ((458, 1094), (458, 1118)),  # 第四教学楼 | 逸夫教学楼
    ((924, 1096), (996, 1096)),  # 电光学院 | 物理学院
    ((936, 1121), (972, 1121)),  # 物理学院 | 自动化学院
    ((926, 1147), (1004, 1147)), # 自动化学院 | 计算机学院
    ((570, 809), (606, 809)),    # 致真楼 | 第二教学楼
    ((824, 785), (852, 785)),    # 环生学院 | 基础化学楼
    ((553, 490), (553, 514)),    # 知识产权学院 | 科技会堂
    ((182, 612), (214, 612)),    # 游泳馆 | 体育中心
    ((360, 619), (404, 619)),    # 校电视台 | 艺文馆
    ((274, 342), (274, 376)),    # 兰杉苑 | 老年活动中心
    ((286, 988), (286, 1006)),   # 八舍 | 七舍
    ((340, 1015), (364, 1015)),  # 十三舍 | 十二舍
    ((134, 1148), (160, 1148)),  # 十六舍C | 十六舍B
    ((218, 1174), (246, 1174)),  # 十七舍B | 十七舍A
    ((252, 1144), (276, 1144)),  # 二十舍C | 二十舍B
    ((252, 1174), (276, 1174)),  # 二十舍B | 二十舍A
    ((504, 1318), (504, 1338)),  # 二十九舍 | 三十舍
]


# The red 校园健身步道 loop, hand traced: the printed stroke is ~2px wide and
# broken by icons, so colour thresholding cannot recover it reliably.
NJ_FITNESS_TRAIL = [
    [116, 790], [130, 762], [250, 756], [460, 755], [492, 762], [530, 756],
    [685, 756], [712, 772], [845, 778], [868, 800], [880, 900], [905, 940],
    [915, 1000], [922, 1180], [905, 1205], [770, 1228], [600, 1250], [470, 1247],
    [300, 1225], [140, 1215], [125, 1200], [112, 1000], [110, 820], [116, 790],
]


def build_nanjing():
    img = cv2.imread(os.path.join(ASSETS, 'campus_nanjing.jpg'))
    h, w = img.shape[:2]
    names, cls = classify(img, NJ_PALETTE)
    idx = {n: i for i, n in enumerate(names)}

    def mask(*ns):
        m = np.zeros((h, w), np.uint8)
        for n in ns:
            m[cls == idx[n]] = 255
        return m

    land = mask('ground', 'road', 'resi', 'grass', 'lake', 'pink', 'orange',
                'yellow', 'blue', 'red')
    land = cv2.morphologyEx(land, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    for x0, y0, x1, y1 in NJ_EXCLUDE:
        land[y0:y1, x0:x1] = 0
    n, labels, stats, _ = cv2.connectedComponentsWithStats(land)
    parcels = np.zeros_like(land)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] > 1800:
            parcels[labels == i] = 255
    outer, _ = cv2.findContours(parcels, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    parcels = np.zeros_like(parcels)
    cv2.drawContours(parcels, outer, -1, 255, -1)
    inside = parcels > 0

    def clipped(*ns):
        m = mask(*ns)
        m[~inside] = 0
        return m

    def cut(m):
        for a, b in NJ_CUTS:
            cv2.line(m, a, b, 0, 7)  # wider than the 5px closing kernel
        return m

    boundaries = contour_polys(parcels, min_area=1800, eps=1.6)
    areas = []
    for pts in contour_polys(clipped('road'), min_area=40, eps=1.2, close=3, rings=True):
        areas.append({'kind': 'road', 'name': '', 'pts': pts})
    for pts in contour_polys(clipped('grass'), min_area=60, eps=1.4, close=3, open_=2):
        areas.append({'kind': 'green', 'name': '', 'pts': pts})
    for pts in contour_polys(clipped('lake'), min_area=80, eps=1.4, close=3, open_=2,
                              min_thickness=5.0):
        areas.append({'kind': 'water', 'name': '', 'pts': pts})
    for pts in contour_polys(clipped('resi'), min_area=30, eps=1.0, open_=3):
        areas.append({'kind': 'residential', 'name': '', 'pts': pts})

    buildings = []
    for colour, category in BUILDING_CLASSES.items():
        # Pink edges appear wherever lawns meet the lavender ground, so services
        # need a thicker minimum than the saturated building colours.
        thickness = 6.0 if colour == 'pink' else 4.0
        for pts in contour_polys(cut(clipped(colour)), min_area=30, eps=1.0, close=5,
                                 drop_icons=True, min_thickness=thickness, min_fill=0.55):
            buildings.append({'category': category, 'pts': pts, 'name': '', 'poiId': None})

    link_buildings(buildings, NANJING_POIS)

    roads = [
        {'kind': 'major', 'name': '中山门大街',
         'pts': [[40, 36], [236, 92], [500, 176], [780, 164], [1280, 140]]},
        {'kind': 'major', 'name': '胜利村路', 'pts': [[70, 70], [74, 700], [92, 1240]]},
        {'kind': 'major', 'name': '南理工路',
         'pts': [[96, 1236], [480, 1262], [760, 1268], [1010, 1214]]},
    ]
    roads.append({'kind': 'trail', 'name': '校园健身步道', 'pts': NJ_FITNESS_TRAIL})

    return assemble('nanjing', '南京校区', '孝陵卫校区 · 依 2023 年版官方校园地图绘制',
                    w, h, boundaries, areas, roads, buildings, NANJING_POIS, 'nj')


# ---------------------------------------------------------------------------
# Jiangyin (illustrated map, hand traced)
# ---------------------------------------------------------------------------

JY_BOUNDARY = [[96, 8], [300, 66], [500, 122], [700, 176], [1000, 212], [1446, 222],
               [1446, 380], [1420, 402], [1408, 884], [102, 886], [84, 540]]

JY_GREEN = [
    [[104, 24], [500, 134], [760, 196], [1000, 226], [1440, 232], [1440, 252],
     [1000, 250], [760, 236], [520, 196], [400, 158], [128, 150], [110, 200]],
    [[992, 420], [1072, 416], [1084, 648], [1004, 662], [976, 560]],
    [[1112, 452], [1290, 446], [1290, 852], [1112, 852]],
    [[962, 700], [1100, 692], [1100, 852], [962, 852]],
    [[242, 532], [408, 532], [408, 678], [242, 678]],
    [[420, 452], [560, 462], [560, 520], [420, 520]],
    [[1360, 420], [1420, 420], [1410, 870], [1350, 870]],
]

JY_SPORTS = [
    [[172, 175], [275, 175], [275, 355], [172, 355]],
    [[285, 175], [403, 175], [403, 365], [285, 365]],
    [[335, 770], [400, 770], [400, 835], [335, 835]],
    [[1280, 710], [1345, 710], [1345, 840], [1280, 840]],
]

JY_ROADS = [
    ('major', '滨江西路', [[90, 0], [300, 58], [500, 116], [700, 168], [1000, 204], [1500, 210]]),
    ('major', '亚包大道', [[64, 0], [72, 470], [84, 942]]),
    ('major', '福星路', [[0, 896], [700, 900], [1400, 900]]),
    ('campus', '', [[120, 200], [132, 166], [405, 170], [520, 205], [640, 235],
                    [760, 268], [1000, 270], [1300, 262], [1314, 290], [1314, 400]]),
    ('campus', '', [[120, 200], [118, 500], [120, 862]]),
    ('campus', '', [[120, 862], [1290, 860]]),
    ('campus', '', [[240, 455], [500, 440], [760, 405], [1000, 395], [1310, 375]]),
    ('campus', '', [[760, 268], [760, 470]]),
    ('campus', '', [[760, 545], [760, 860]]),
    ('campus', '', [[110, 520], [410, 520], [560, 470]]),
    ('campus', '', [[410, 170], [410, 862]]),
    ('campus', '', [[237, 500], [237, 862]]),
    ('campus', '', [[1105, 445], [1105, 860]]),
    ('campus', '', [[1300, 400], [1290, 862]]),
    ('campus', '', [[880, 405], [970, 470], [992, 560], [962, 650], [905, 690]]),
    ('path', '', [[540, 690], [700, 690], [830, 690], [960, 700]]),
]

# (poi id or None, category, polygon) -- traced from the official illustration.
JY_BUILDINGS = [
    ('jy_stand', 'sports', rect(138, 190, 162, 330)),
    ('jy_gym', 'sports', rect(140, 360, 245, 440)),
    ('jy_gongxun', 'academic', rect(245, 380, 395, 445)),
    ('jy_pool', 'sports', rect(145, 445, 215, 490)),
    ('jy_dorm_5a', 'dorm', rect(418, 205, 520, 238)),
    ('jy_dorm_5b', 'dorm', rect(418, 245, 520, 284)),
    ('jy_dorm_6a', 'dorm', rect(418, 290, 520, 328)),
    ('jy_dorm_6b', 'dorm', rect(418, 335, 520, 368)),
    ('jy_zhizhi', 'academic', rect(492, 390, 545, 425)),
    ('jy_zhizhen', 'academic', rect(430, 425, 500, 455)),
    ('jy_shop_north', 'service', rect(530, 200, 560, 225)),
    ('jy_yinghuayuan', 'dining', rect(550, 238, 600, 282)),
    ('jy_zhili', 'academic', [[610, 240], [715, 240], [715, 335], [610, 335]]),
    ('jy_bianlitang', 'academic', rect(565, 305, 605, 370)),
    ('jy_zhixin', 'academic', rect(610, 342, 715, 388)),
    ('jy_power', 'service', rect(800, 285, 822, 330)),
    ('jy_dingxin', 'academic', [[822, 296], [880, 288], [905, 305], [905, 368], [815, 370]]),
    ('jy_service_hall', 'service', rect(770, 388, 905, 404)),
    ('jy_furongyuan', 'dining', rect(940, 280, 985, 370)),
    ('jy_qinmin', 'academic', rect(1000, 285, 1060, 312)),
    ('jy_mingde', 'academic', rect(1065, 285, 1130, 312)),
    ('jy_chengyi', 'academic', rect(1140, 285, 1205, 312)),
    ('jy_dorm_9a', 'dorm', rect(1215, 285, 1300, 325)),
    ('jy_dorm_9b', 'dorm', rect(1215, 330, 1300, 358)),
    ('jy_xingzhi', 'academic', rect(1000, 335, 1060, 362)),
    ('jy_dorm_7', 'dorm', rect(1065, 330, 1135, 362)),
    ('jy_dorm_8', 'dorm', rect(1140, 330, 1210, 362)),
    ('jy_shop_east', 'service', rect(1240, 262, 1285, 284)),
    ('jy_dorm_10a', 'dorm', rect(1110, 410, 1185, 442)),
    ('jy_dorm_10b', 'dorm', rect(1110, 455, 1190, 485)),
    ('jy_dorm_11a', 'dorm', rect(1210, 405, 1290, 445)),
    ('jy_dorm_11b', 'dorm', rect(1210, 452, 1295, 482)),
    ('jy_apt_01', 'service', rect(1318, 405, 1376, 430)),
    ('jy_apt_02', 'service', rect(1302, 465, 1360, 490)),
    ('jy_apt_03', 'service', rect(1302, 520, 1362, 545)),
    ('jy_apt_04', 'service', rect(1300, 588, 1360, 612)),
    ('jy_apt_05', 'service', rect(1298, 645, 1358, 668)),
    ('jy_library', 'academic', rect(690, 470, 828, 548)),
    ('jy_onestop', 'service', rect(615, 488, 690, 515)),
    ('jy_clock', 'academic', rect(630, 582, 658, 606)),
    ('jy_expert_01', 'service', rect(890, 470, 935, 490)),
    ('jy_expert_02', 'service', rect(905, 515, 952, 535)),
    ('jy_expert_03', 'service', rect(915, 578, 960, 598)),
    ('jy_expert_04', 'service', rect(930, 622, 982, 642)),
    ('jy_clinic', 'service', rect(885, 645, 925, 665)),
    ('jy_intl', 'academic', rect(140, 560, 225, 672)),
    ('jy_dorm_1a', 'dorm', rect(140, 682, 235, 710)),
    ('jy_dorm_2a', 'dorm', rect(245, 682, 328, 710)),
    ('jy_dorm_1b', 'dorm', rect(140, 722, 235, 758)),
    ('jy_dorm_2b', 'dorm', rect(245, 722, 330, 758)),
    ('jy_dorm_3a', 'dorm', rect(140, 772, 235, 805)),
    ('jy_dorm_4a', 'dorm', rect(245, 765, 330, 800)),
    ('jy_dorm_3b', 'dorm', rect(140, 812, 235, 845)),
    ('jy_dorm_4b', 'dorm', rect(245, 812, 330, 845)),
    ('jy_shop_west', 'service', rect(305, 676, 340, 690)),
    ('jy_lanyuan', 'dining', rect(345, 690, 400, 752)),
    ('jy_zhidao', 'academic', rect(430, 575, 510, 620)),
    ('jy_zhiyuan_w', 'academic', rect(430, 628, 520, 680)),
    ('jy_gewu', 'academic', [[425, 700], [510, 700], [510, 740], [525, 740], [525, 845],
                             [425, 845], [425, 805], [510, 805], [510, 760], [425, 760]]),
    ('jy_zhengxin', 'academic', [[545, 618], [610, 618], [610, 655], [665, 655],
                                 [665, 688], [600, 688], [600, 648], [545, 648]]),
    ('jy_zhiyuan', 'academic', [[590, 700], [690, 700], [690, 830], [590, 830],
                                [590, 800], [650, 800], [650, 760], [590, 760]]),
    ('jy_zhishan', 'academic', [[805, 702], [930, 700], [930, 782], [870, 782],
                                [870, 832], [835, 832], [835, 782], [805, 782]]),
    ('jy_admin', 'service', rect(880, 808, 925, 836)),
]


def build_jiangyin():
    img = cv2.imread(os.path.join(ASSETS, 'campus_jiangyin.jpg'))
    h, w = img.shape[:2]
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    water = cv2.inRange(hsv, (95, 45, 150), (120, 160, 255))
    campus = np.zeros((h, w), np.uint8)
    cv2.fillPoly(campus, [np.int32(JY_BOUNDARY)], 255)
    campus = cv2.dilate(campus, np.ones((25, 25), np.uint8))
    lake_and_canal = cv2.bitwise_and(water, campus)

    areas = [{'kind': 'green', 'name': '', 'pts': pts} for pts in JY_GREEN]
    areas += [{'kind': 'sports', 'name': '', 'pts': pts} for pts in JY_SPORTS]
    for pts in contour_polys(lake_and_canal, min_area=400, eps=1.6, close=7, open_=3):
        areas.append({'kind': 'water', 'name': '', 'pts': pts})
    river = cv2.bitwise_and(water, cv2.bitwise_not(campus))
    river[:, :1380] = 0
    for pts in contour_polys(river, min_area=2000, eps=2.0, close=9):
        areas.append({'kind': 'water', 'name': '', 'pts': pts})

    roads = [{'kind': k, 'name': n, 'pts': p} for k, n, p in JY_ROADS]
    poi_by_id = {p['id']: p for p in JIANGYIN_POIS}
    buildings = []
    for pid, category, pts in JY_BUILDINGS:
        poi = poi_by_id.get(pid)
        buildings.append({
            'category': poi['category'] if poi else category,
            'pts': pts,
            'name': poi['name'] if poi else '',
            'poiId': pid if poi else None,
        })

    return assemble('jiangyin', '江阴校区', '江阴临港校区 · 依官方校园导览图绘制',
                    w, h, [JY_BOUNDARY], areas, roads, buildings, JIANGYIN_POIS, 'jy')


# ---------------------------------------------------------------------------


def assemble(cid, name, subtitle, w, h, boundaries, areas, roads, buildings, pois, prefix):
    out_buildings = []
    for i, b in enumerate(buildings):
        c = polygon_center(b['pts'])
        entry = {
            'id': f'{prefix}_b{i:03d}',
            'name': b['name'],
            'category': b['category'],
            'pts': b['pts'],
            'center': [round(c[0], 1), round(c[1], 1)],
        }
        if b.get('poiId'):
            entry['poiId'] = b['poiId']
        out_buildings.append(entry)
    return {
        'id': cid, 'name': name, 'subtitle': subtitle,
        'width': float(w), 'height': float(h),
        'boundaries': boundaries, 'areas': areas, 'roads': roads,
        'buildings': out_buildings, 'pois': finalize_pois(pois),
    }


def main():
    data = {'version': 2, 'campuses': [build_nanjing(), build_jiangyin()]}
    out = os.path.join(ASSETS, 'campus_vector_data.json')
    with open(out, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, separators=(',', ':'))
    for c in data['campuses']:
        linked = sum(1 for b in c['buildings'] if 'poiId' in b)
        print(f"{c['id']}: {len(c['buildings'])} buildings ({linked} linked), "
              f"{len(c['areas'])} areas, {len(c['pois'])} pois")


if __name__ == '__main__':
    main()
