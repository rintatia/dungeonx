import math
MOBS = {"slime1": (10,3,4), "slime2": (15,4,6), "slime3": (26,6,10), "orc1": (18,5,8), "orc2": (22,6,10), "orc3": (30,8,14),
        "vamp1": (20,6,11), "vamp2": (24,7,12), "vamp3": (34,9,16), "plant1": (16,5,7), "plant2": (20,6,9), "plant3": (26,7,12)}
def run(P, verbose=True):
    hpk, atkk, expk = P["hp_g"], P["atk_g"], P["exp_g"]
    lv, xp = 1, 0
    rows = []
    for f in range(1, 61):
        rooms = 7 + min(f, 12) - 1
        per = 1.5 + min(f // 2, 4)
        n = rooms * per * 0.7
        avg_hp = sum(v[0] for v in MOBS.values()) / 12
        avg_atk = sum(v[1] for v in MOBS.values()) / 12
        avg_exp = sum(v[2] for v in MOBS.values()) / 12
        gain = n * avg_exp * (1 + expk * (f - 1)) * 1.2   # grades add ~20%
        # level at the start of the floor
        php = P["php0"] + P["php_lv"] * (lv - 1)
        patk = P["patk0"] + P["patk_lv"] * (lv - 1)
        pdef = P["pdef_lv"] * (lv - 1)
        mhp = avg_hp * hpk ** (f - 1)
        matk = avg_atk * atkk ** (f - 1)
        red = 40 / (40 + pdef)
        hits_kill = mhp / patk
        hits_die = php / max(1, matk * red)
        if f % 3 == 0:
            bhp = 30 * hpk ** (f - 1) * P["boss_hp"]
            batk = 8 * atkk ** (f - 1) * P["boss_atk"] * 1.3
            rows.append((f, lv, php, patk, round(hits_kill, 1), round(hits_die, 1), round(bhp / patk), round(php / max(1, batk * red), 1)))
        xp += gain
        while xp >= 20 * lv ** 1.5:
            xp -= 20 * lv ** 1.5
            lv += 1
    if verbose:
        print("floor lv  php patk | hits-to-kill mob | hits-to-die mob | boss hits-to-kill | boss slams-to-die")
        for r in rows:
            if r[0] in (3, 6, 9, 15, 21, 30, 39, 45, 51, 60):
                print("%5d %3d %4d %4d | %5s | %5s | %5s | %5s" % r)
    return rows
OLD = dict(hp_g=1.06, atk_g=1.045, exp_g=0.1, php0=30, php_lv=6, patk0=4, patk_lv=1.5, pdef_lv=0.8, boss_hp=6, boss_atk=2.0)
print("OLD"); run(OLD)

def run2(P, verbose=True):
    lv, xp = 1, 0
    rows = []
    for f in range(1, 61):
        rooms = 7 + min(f, 12) - 1
        per = 1.5 + min(f // 2, 4)
        n = rooms * per * 0.7
        avg_hp, avg_atk, avg_exp = 21.75, 6.0, 10.75
        gain = n * avg_exp * (1 + P["exp_g"] * (f - 1)) * 1.2
        php = 30 + 6 * (lv - 1); patk = 4 + 1.5 * (lv - 1); pdef = 0.8 * (lv - 1)
        hm = 1 + P["a"] * (f - 1); am = (1 + P["b"] * (f - 1)) * P["atk0"]
        red = 40 / (40 + pdef)
        if f % 3 == 0:
            rows.append((f, lv, php, int(patk), round(avg_hp * hm / patk, 1), round(php / (avg_atk * am * red), 1),
                         round(30 * hm * P["boss_hp"] / patk), round(php / (8 * am * P["boss_atk"] * 1.3 * red), 1)))
        xp += gain
        while xp >= P["xk"] * lv ** P["xe"]:
            xp -= P["xk"] * lv ** P["xe"]; lv += 1
    if verbose:
        print("floor lv  php patk | kill | die | boss kill | boss slams")
        for r in rows:
            if r[0] in (3, 6, 9, 15, 21, 30, 39, 45, 51, 60):
                print("%5d %3d %4d %4d | %4s | %4s | %4s | %4s" % r)
    return rows
NEW = dict(a=0.19, b=0.17, atk0=0.75, exp_g=0.04, xk=20, xe=1.6, boss_hp=5, boss_atk=1.0)
print("NEW"); run2(NEW)
