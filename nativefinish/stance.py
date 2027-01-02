"""Shape the three-second hold using Emma's own pre-draw pose changes."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as R
from installer.steps3026 import items


def parents(skeleton):
    _, offset, count = items(skeleton)[8]
    assert count == 166
    links = np.frombuffer(skeleton, '<i2', count, offset+32)
    assert links[0] == -1 and np.all(links[1:] < np.arange(1,count))
    assert list(links[[55,56,57,61,63,66,131,133,136,152]]) == [7,55,56,59,61,63,129,131,133,136]
    return links


def turn(axis, degrees):
    return R.from_rotvec(axis*np.deg2rad(degrees)[:,None]).as_matrix()


def mul(matrix, vector):
    return (matrix @ vector[...,None])[...,0]


def inv(matrix):
    return matrix.swapaxes(-1,-2)


def unit(v):
    return v / np.linalg.norm(v,axis=-1,keepdims=True)


def align(a,b):
    axis = np.cross(unit(a), unit(b))
    size = np.linalg.norm(axis,axis=-1)
    assert np.all((a*b).sum(axis=-1)>0)
    # arcsin(x)/x is one at zero deflection.
    return R.from_rotvec(axis/np.sinc(np.arcsin(size)[:,None]/np.pi)).as_matrix()


def world(pos, local, links):
    # No scaled ancestors on the arm, torso or leg chains.
    xyz, orient = pos.copy(), local.copy()
    for j,parent in enumerate(links[1:],1):
        xyz[:,j] = xyz[:,parent]+mul(orient[:,parent],pos[:,j])
        orient[:,j] = orient[:,parent] @ local[:,j]
    return xyz, orient


def matrices(q):
    return R.from_quat(q.reshape(-1,4)).as_matrix().reshape(*q.shape[:-1],3,3)


def hold_pose(pos, rot, original, at, action, links):
    t = np.arange(91)/30
    def curve(times, values):
        return PchipInterpolator(times,values)(t)
    # Settle, inhale, exhale into the stance, tighten, release. These cues
    # depend only on the clip, never on attack, recovery or draw decisions.
    keys = [0,.13,.49,1.31,2.19,2.58,2.87,3]
    breath = curve(keys,[0,-.13,-.46,1,-.68,-.44,-.05,0])
    lean = curve(keys,[0,.38,1.4,-.8,3.3,2.65,.35,0])
    peak = 1.54 if action==3060 else 1.87
    feint = curve([0,peak-.16,peak,peak+.22,peak+.38,3],[0,0,1,-.12,0,0])
    tension = curve([0,.45,1.3,2.22,2.53,2.88,3],[0,.21,.08,.43,1,.12,0])
    # Sample a small section of the original 60 Hz motion, preserving
    # shoulder, sleeve and finger articulation without beginning the cut.
    offset = curve(keys,[0,3,7,-2.5,10,12,2,0])+4*feint
    u = at*2+offset
    i = np.floor(u).astype(int)
    qa, qb = original[i],original[i+1]
    qb = np.where((qa*qb).sum(axis=-1,keepdims=True)<0,-qb,qb)
    ref = matrices(qa+(qb-qa)*(u-i)[:,None,None])
    local = matrices(rot)
    anchor, rest = world(pos,local,links)
    local[:,55:97] = ref[:,55:97]
    local[:,129:152] = ref[:,129:152]
    local[:,153:] = ref[:,153:]
    # Shape the spine around the actor's lateral axis while the hips,
    # scabbard, feet and extracted root stay on the original pose.
    lateral = np.array([1.,0.,0.])
    lift = np.zeros((91,3))
    lift[:,1] = .006*breath-.0025*feint
    for j,share in [(55,.32),(56,.39),(57,.29)]:
        parent = world(pos,local,links)[1][:,links[j]]
        pos[:,j] += mul(inv(parent),lift*share)
        local[:,j] = inv(parent) @ turn(lateral,-share*(lean+1.4*feint)) @ parent @ local[:,j]
    xyz, axes = world(pos,local,links)
    # Stabilise the gaze with a small chin dip; keep the native neck motion.
    local[:,96] = inv(axes[:,95]) @ turn(lateral,-.42*lean-.38*feint) @ rest[:,96]
    for arm, elbow, hand, sign in [(61,63,66,-1),(131,133,136,1)]:
        shoulder = xyz[:,arm]
        target = anchor[:,hand]
        reach = target-shoulder
        length = np.linalg.norm(reach,axis=1)
        a,b = (np.linalg.norm(pos[:,j],axis=1) for j in (elbow,hand))
        assert np.all((abs(a-b)<length) & (length<a+b))
        line = unit(reach)
        along = ((length**2+a*a-b*b)/(2*length))[:,None]
        guide = xyz[:,elbow]-shoulder
        pole = unit(guide-line*(guide*line).sum(axis=1)[:,None])
        # Short elbow check, stronger on the sword arm.
        pole = mul(turn(line,sign*(.65*tension+(2.25 if sign>0 else .85)*feint)),pole)
        joint = shoulder+line*along+pole*np.sqrt(a[:,None]**2-along**2)
        upper = align(guide,joint-shoulder) @ axes[:,arm]
        lower = align(xyz[:,hand]-xyz[:,elbow],target-joint) @ axes[:,elbow]
        local[:,arm] = inv(axes[:,links[arm]]) @ upper
        local[:,elbow] = inv(upper) @ lower
        local[:,hand] = inv(lower) @ rest[:,hand]
    rot[1:-1] = R.from_matrix(local[1:-1].reshape(-1,3,3)).as_quat().reshape(89,-1,4)


def check_pose(pos,rot,links):
    xyz,axes = world(pos,matrices(rot),links)
    excursion = np.linalg.norm(xyz-xyz[0],axis=2)*1000
    fixed = [21,43,53,66,82,136,152]
    drift = excursion[:,fixed].max()
    head = excursion[:,96].max()
    chest = excursion[:,95].max()
    angle = np.rad2deg(R.from_matrix((inv(axes[0,fixed]) @ axes[:,fixed]).reshape(-1,3,3)).magnitude()).max()
    print(f'head {head:.1f} mm, collar {chest:.1f} mm, contact drift {drift:.2f} mm / {angle:.2f} deg')
    assert drift<2.5 and angle<.35
    assert 10<head<55 and 8<chest<50
    assert np.linalg.norm(np.diff(xyz[:,96],axis=0),axis=1).max()<.006
    assert np.array_equal(pos[0],pos[-1]) and np.allclose(abs((rot[0]*rot[-1]).sum(axis=1)),1,atol=1e-6)
