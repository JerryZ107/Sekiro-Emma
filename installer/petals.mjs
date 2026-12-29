import assert from 'node:assert/strict'
import fs from 'node:fs'
import { Action, BasicNode, NodeAttributes, StaticNodeTransform, OneTimeEmitter, PointEmitterShape,
  ParticleAcceleration, ParticleAttributes, PointSprite, RandomDeltaProperty } from '../../苇名一心/blade/package/dist/fxr.js'
import { AttachMode, FXR, Game, InitialDirection, Keyframe, LinearProperty, NodeTranslation } from '../../苇名一心/blade/package/dist/fxr.js'

// FXR.read starts at byte zero even when a Node Buffer shares an allocation.
const readEffect = bytes => FXR.read(Uint8Array.from(bytes).buffer, Game.Sekiro)
const source = readEffect(fs.readFileSync('payload/revive.fxr'))
assert.equal(source.id, 300053)
const copy = source.clone()
copy.id = 300953
// Retain the transform and emitter parents, but only the sakura mesh leaf.
const visuals = copy.root.nodes[1]
const emitter = visuals.nodes[0]
const petals = emitter.nodes.filter(n => n.getResources(false).models.includes(4017))
assert.equal(petals.length, 1)
assert.equal(petals[0].configs[0].appearance.type, 605)
assert.equal(petals[0].nodes.length, 0)
copy.root.nodes.splice(0, copy.root.nodes.length, visuals)
visuals.nodes.splice(0, visuals.nodes.length, emitter)
emitter.nodes.splice(0, emitter.nodes.length, ...petals)
// Only the source follows the torso path.
const rain = petals[0].configs[0]
assert.equal(visuals.configs[0].emitterShape.direction, InitialDirection.Up)
assert.equal(rain.emitterShape.direction, InitialDirection.Down)
// Ground dummy 203 follows character yaw, with +Y up and forward along -Z.
// Wolf's 300053 starts at Spine2 dummy 220, about 6.2 cm above the ground
// at frame 1 of 110031. Preserve both upward offsets inside the original FXR.
const wolfHeight = Math.fround(.062)
visuals.configs[0].nodeTransform = new StaticNodeTransform({offset:[0, wolfHeight, 0]})
// Horizontal midpoint of Spine dummies 204 and 205 in a000_020160.hkx.
// Each row is elapsed frames at 30 fps, local X and Z. Frame 5 is time zero.
visuals.configs[0].nodeAttributes.attachment = AttachMode.DummyPoly
const torsoXZ = [
  [0, 0.07230, 0.03051], [1, 0.07377, 0.00766], [1.25, 0.05948, -0.00788],
  [1.5, 0.04258, -0.02057], [1.75, 0.02369, -0.02995], [2, 0.00351, -0.03569],
  [5, -0.02426, -0.04055], [8, -0.03923, -0.03992], [9.5, -0.04336, -0.03715],
  [13, -0.04692, -0.02515], [17.75, -0.04839, -0.00577], [20.75, -0.04492, 0.00876],
  [22.75, -0.03821, 0.01766], [25, -0.02637, 0.02600], [26, -0.01803, 0.03010],
  [28.25, 0.00842, 0.04463], [30, 0.02693, 0.06082], [31.75, 0.03834, 0.07617],
  [33, 0.04201, 0.08280], [37, 0.04414, 0.08854], [46, 0.05356, 0.11813],
  [49, 0.05050, 0.12460], [51, 0.04684, 0.12253], [58, 0.03370, 0.09546],
  [61, 0.03022, 0.08929], [63, 0.03063, 0.08348], [64, 0.03306, 0.08242],
  [65, 0.03826, 0.08349], [67, 0.05186, 0.09016], [70, 0.06848, 0.10565],
  [72, 0.07676, 0.10966], [76, 0.08528, 0.10216], [78, 0.08715, 0.09772],
  [80, 0.08573, 0.09485], [83, 0.08152, 0.09255], [85, 0.07614, 0.09177],
  // Cut the original 85..93 segment at frame 90 without retiming the path.
  [90, 0.0535775, 0.0826075],
]
const emissionFrames = 95 - 5
const duration = Math.fround(emissionFrames / 30)
assert.equal(torsoXZ.at(-1)[0], emissionFrames)
// The three-second spawn window is independent of each petal's lifetime.
for (const config of [visuals.configs[0], emitter.configs[0], rain]) {
  config.nodeAttributes.duration.value = duration
}
// At 60 ticks/s three seconds of live petals can exceed the old cap of 240.
rain.emitter.maxConcurrent.value = 512
visuals.configs[0].nodeMovement = new NodeTranslation({
  translation: new LinearProperty(false, torsoXZ.map(([frame, x, z]) =>
    new Keyframe(Math.fround(frame / 30), [Math.fround(x), 0, Math.fround(z)]))),
})
emitter.configs[0].nodeAttributes.attachment = AttachMode.Parent
rain.nodeAttributes.attachment = AttachMode.Parent
// Sample the emitter position once at birth. Bias the launch towards the
// rim of an upward cone, then let world gravity bend the path downwards.
// Keep the mesh's random spin, but remove random turns and external forces.
rain.particleAttributes.attachment = AttachMode.None
rain.emitterShape.direction = InitialDirection.Up
rain.directionSpread.angle.value = 80
rain.directionSpread.distribution = -.5
rain.particleModifier.speed = RandomDeltaProperty(.375, .09375, 591464068)
rain.particleMovement = new ParticleAcceleration({gravity: .5625})
rain.particleForceMovement = new Action()
// A point at the exact centre of the spawn box, plus a separate reference
// above the character origin. Neither point drifts with the falling petals.
function marker(attachment, offset, color) {
  return new BasicNode([
    new NodeAttributes({duration, attachment}),
    new StaticNodeTransform({offset}),
    new OneTimeEmitter(), new PointEmitterShape(),
    new ParticleAttributes({duration, attachment:AttachMode.Parent}),
    new PointSprite({texture:1, size:.046875, color1:color, color2:color, color3:color, rgbMultiplier:2}),
  ])
}
emitter.nodes.push(marker(AttachMode.Parent, [...rain.nodeTransform.offset], [0,1,1,1]))
copy.root.nodes.push(marker(AttachMode.DummyPoly, [0, Math.fround(1.68), 0], [1,.75,0,1]))
const bytes = Buffer.from(copy.toArrayBuffer(Game.Sekiro))
const result = readEffect(bytes)
assert.equal(result.id, 300953)
const anchor = result.root.nodes[0]
const parent = anchor.nodes[0]
const leaf = parent.nodes[0].configs[0]
assert.equal(anchor.configs[0].nodeAttributes.attachment, AttachMode.DummyPoly)
const path = anchor.configs[0].nodeMovement.toJSON().translation
assert.equal(path.keyframes.at(-1).position, duration)
assert.equal(duration, 3)
for (const marker of [parent.nodes[1], result.root.nodes[1]]) {
  assert.equal(marker.configs[0].nodeAttributes.duration.value, duration)
  assert.equal(marker.configs[0].particleAttributes.duration.value, duration)
}
for (const config of [anchor.configs[0], parent.configs[0], leaf]) {
  assert.equal(config.nodeAttributes.duration.value, duration)
}
assert.equal(leaf.particleAttributes.duration.value, 3)
assert.equal(leaf.emitter.totalEmissions.value, -1)
assert.equal(leaf.emitter.maxConcurrent.value, 512)
assert.equal(path.function, 'Linear')
assert.equal(path.keyframes.length, torsoXZ.length)
assert.ok(path.keyframes.every(key => key.value[1] === 0))
assert.equal(parent.configs[0].nodeAttributes.attachment, AttachMode.Parent)
assert.equal(leaf.nodeAttributes.attachment, AttachMode.Parent)
assert.equal(leaf.particleAttributes.attachment, AttachMode.None)
assert.equal(leaf.emitterShape.direction, InitialDirection.Up)
assert.ok(leaf.particleMovement instanceof ParticleAcceleration)
assert.equal(leaf.particleMovement.acceleration.value, 0)
assert.equal(leaf.particleForceMovement.toJSON(), null)
// Check the highest and lowest trajectories after serialization. Even the
// steepest launch should crest within a second and fall before fading out.
const speed = leaf.particleModifier.speed.toJSON()
const spread = leaf.directionSpread.angle.value * Math.PI / 180
const gravity = leaf.particleMovement.gravity.value
const life = leaf.particleAttributes.duration.value
const fastest = speed.value + speed.modifiers[0].max
const slowest = speed.value - speed.modifiers[0].max
const drop = vy => gravity * life ** 2 / 2 - vy * life
assert.ok(fastest / gravity < 1)
assert.ok(drop(fastest) > 1 && drop(slowest * Math.cos(spread)) < 2.6)
assert.ok(slowest * Math.sin(spread) * life > .75)
assert.deepEqual(anchor.configs[0].nodeTransform.offset.map(x=>x+0), [0,wolfHeight,0])
assert.deepEqual(parent.configs[0].nodeTransform.offset.map(x=>x+0), [0,0,1])
assert.deepEqual(leaf.nodeTransform.offset.map(x=>x+0), [0,0,1])
assert.deepEqual(parent.nodes[1].configs[0].nodeTransform.offset, leaf.nodeTransform.offset)
assert.equal(result.root.nodes[1].configs[0].nodeAttributes.attachment, AttachMode.DummyPoly)
const expected = {textures: [{resource:1,type:'a'}], models: [4017], anibnds: [], sounds: []}
assert.deepEqual(result.getResources(), expected)
// The FXR axis conversion can return negative zero for new transforms.
const normalize = action => JSON.parse(JSON.stringify(action.toJSON()))
assert.deepEqual(normalize(result), normalize(copy))
fs.writeFileSync('payload/f000300953.fxr.new', bytes)
// Keep the DLL's position estimates tied to the serialized path.
const header = [
  '// Generated by installer/petals.mjs --write-path from FXR 300953.',
  'static constexpr float petalCenterHeight = '+ (wolfHeight + 2).toFixed(6) +'f;',
  'static constexpr PetalKey petalKeys[] = {',
  ...path.keyframes.map(({position,value}) =>
    ' {' + [position,value[0],value[2]].map(x => x.toFixed(9)+'f').join(',') + '},'),
  '};', '',
].join('\n')
const include = '../nativefinish/petalpath.inc'
if (process.argv.includes('--write-path')) fs.writeFileSync(include, header)
assert.equal(fs.readFileSync(include,'utf8').replaceAll('\r\n','\n'), header)
console.log('Verified 300953 midpoint, Wolf height and position markers', expected)
