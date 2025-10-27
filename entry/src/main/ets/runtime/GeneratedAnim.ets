import { Ease, clamp01, applyEase } from './GeneratedEase';

export interface Vec2 {
  x: number;
  y: number;
}

export interface KFNumber {
  time: number;
  value: number;
  hold: boolean;
  ease: Ease | null;
}

export interface KFVec2 {
  time: number;
  x: number;
  y: number;
  hold: boolean;
  ease: Ease | null;
}

export interface Anchor {
  px: number;
  py: number;
  hinx: number | null;
  hiny: number | null;
  houtx: number | null;
  houty: number | null;
}

export interface PathValue {
  anchors: Anchor[];
  closed: boolean;
}

export interface KFPath {
  time: number;
  value: PathValue;
  hold: boolean;
  ease: Ease | null;
}

export interface Tracks {
  position: KFVec2[];
  scale: KFVec2[];
  rotation: KFNumber[];
  path: KFPath[];
}

export interface ShapeStyle {
  pivot: Vec2;
  strokeColorHex: string | null;
  strokeWidth: number;
  opacity: number;
  fillColorHex: string | null;
  fillGradientId: string | null;
  fillGradientStart: Vec2 | null;
  fillGradientEnd: Vec2 | null;
}

export interface ShapeAnim {
  tracks: Tracks;
  style: ShapeStyle;
}

export interface AnimFile {
  id: string;
  name: string;
  duration: number;
  loop: boolean;
  fps: number;
  anims: Record<string, ShapeAnim>;
}

export interface AnimTransform {
  position: Vec2;
  scale: Vec2;
  rotation: number;
}

export interface AnimDatabase {
  files: AnimFile[];
}

function createVec2(x: number, y: number): Vec2 {
  return { x, y };
}

function createEase(c1x: number, c1y: number, c2x: number, c2y: number): Ease {
  return { c1x, c1y, c2x, c2y };
}

function createKFNumber(time: number, value: number, hold: boolean, ease: Ease | null): KFNumber {
  return { time, value, hold, ease };
}

function createKFVec2(time: number, x: number, y: number, hold: boolean, ease: Ease | null): KFVec2 {
  return { time, x, y, hold, ease };
}

function createAnchor(
  px: number,
  py: number,
  hinx: number | null,
  hiny: number | null,
  houtx: number | null,
  houty: number | null
): Anchor {
  return { px, py, hinx, hiny, houtx, houty };
}

function createPathValue(anchors: Anchor[], closed: boolean): PathValue {
  return { anchors, closed };
}

function createKFPath(time: number, value: PathValue, hold: boolean, ease: Ease | null): KFPath {
  return { time, value, hold, ease };
}

function createShapeStyle(overrides?: Partial<ShapeStyle>): ShapeStyle {
  const base: ShapeStyle = {
    pivot: createVec2(0, 0),
    strokeColorHex: null,
    strokeWidth: 0,
    opacity: 1,
    fillColorHex: '#7affad',
    fillGradientId: null,
    fillGradientStart: null,
    fillGradientEnd: null
  };
  if (!overrides) {
    return base;
  }
  return {
    pivot: overrides.pivot ?? base.pivot,
    strokeColorHex: overrides.strokeColorHex ?? base.strokeColorHex,
    strokeWidth: overrides.strokeWidth ?? base.strokeWidth,
    opacity: overrides.opacity ?? base.opacity,
    fillColorHex: overrides.fillColorHex ?? base.fillColorHex,
    fillGradientId: overrides.fillGradientId ?? base.fillGradientId,
    fillGradientStart: overrides.fillGradientStart ?? base.fillGradientStart,
    fillGradientEnd: overrides.fillGradientEnd ?? base.fillGradientEnd
  };
}

const defaultEase = createEase(0.42, 0.0, 0.58, 1.0);

const squareAnchors: Anchor[] = [
  createAnchor(-40, -40, null, null, null, null),
  createAnchor(40, -40, null, null, null, null),
  createAnchor(40, 40, null, null, null, null),
  createAnchor(-40, 40, null, null, null, null)
];

const diamondAnchors: Anchor[] = [
  createAnchor(0, -50, null, null, null, null),
  createAnchor(50, 0, null, null, null, null),
  createAnchor(0, 50, null, null, null, null),
  createAnchor(-50, 0, null, null, null, null)
];

const squarePath = createPathValue(squareAnchors, true);
const diamondPath = createPathValue(diamondAnchors, true);

const idleShapeTracks: Tracks = {
  position: [
    createKFVec2(0, 0, 0, true, null),
    createKFVec2(2.5, 0, 0, true, null)
  ],
  scale: [
    createKFVec2(0, 1, 1, true, null),
    createKFVec2(2.5, 1, 1, true, null)
  ],
  rotation: [
    createKFNumber(0, 0, true, null),
    createKFNumber(2.5, 0, true, null)
  ],
  path: [
    createKFPath(0, squarePath, true, null),
    createKFPath(2.5, squarePath, true, null)
  ]
};

const moveShapeTracks: Tracks = {
  position: [
    createKFVec2(0, -120, 40, true, null),
    createKFVec2(1.5, 120, -40, false, defaultEase),
    createKFVec2(3.0, -120, 40, false, defaultEase)
  ],
  scale: [
    createKFVec2(0, 0.9, 0.9, true, null),
    createKFVec2(1.5, 1.15, 1.15, false, defaultEase),
    createKFVec2(3.0, 0.9, 0.9, false, defaultEase)
  ],
  rotation: [
    createKFNumber(0, 0, true, null),
    createKFNumber(1.5, 30, false, defaultEase),
    createKFNumber(3.0, 0, false, defaultEase)
  ],
  path: [
    createKFPath(0, diamondPath, true, null),
    createKFPath(1.5, diamondPath, true, null),
    createKFPath(3.0, diamondPath, true, null)
  ]
};

const fadeShapeTracks: Tracks = {
  position: [
    createKFVec2(0, 180, 140, true, null),
    createKFVec2(3.0, 220, 220, false, defaultEase)
  ],
  scale: [
    createKFVec2(0, 1, 1, true, null),
    createKFVec2(3.0, 1.2, 1.2, false, defaultEase)
  ],
  rotation: [
    createKFNumber(0, -15, true, null),
    createKFNumber(3.0, 15, false, defaultEase)
  ],
  path: [
    createKFPath(0, squarePath, true, null),
    createKFPath(3.0, squarePath, true, null)
  ]
};

const idleShapeStyle = createShapeStyle({ strokeColorHex: '#2d2d2d', strokeWidth: 2, fillColorHex: '#7affad' });
const moveShapeStyle = createShapeStyle({ strokeColorHex: '#2d2d2d', strokeWidth: 3, fillColorHex: '#ff7af4' });
const fadeShapeStyle = createShapeStyle({ strokeColorHex: '#2d2d2d', strokeWidth: 2, fillColorHex: '#7aa8ff' });

const idleShape: ShapeAnim = {
  tracks: idleShapeTracks,
  style: idleShapeStyle
};

const moveShape: ShapeAnim = {
  tracks: moveShapeTracks,
  style: moveShapeStyle
};

const fadeShape: ShapeAnim = {
  tracks: fadeShapeTracks,
  style: fadeShapeStyle
};

const animationOne: AnimFile = {
  id: 'ce2958a2-ff87-4210-940b-c29f34570120',
  name: 'Animation 1',
  duration: 3.0,
  loop: true,
  fps: 24.0,
  anims: {
    '69c6028d-8d21-459d-bbeb-f950071c0ccf': idleShape,
    '1300e7d9-b1d6-44ba-aa81-1bee61913ae4': moveShape
  }
};

const animationTwo: AnimFile = {
  id: 'c98502cd-f1a8-4a1c-998b-1ab4a2b7ce98',
  name: 'Animation 2',
  duration: 3.0,
  loop: true,
  fps: 24.0,
  anims: {
    '69c6028d-8d21-459d-bbeb-f950071c0ccf': moveShape,
    '1300e7d9-b1d6-44ba-aa81-1bee61913ae4': fadeShape
  }
};

export const GeneratedAnimDB: AnimDatabase = {
  files: [animationOne, animationTwo]
};

export function evalNumberTrack(keys: KFNumber[], time: number): number | null {
  if (!keys.length) {
    return null;
  }
  if (time <= keys[0].time) {
    return keys[0].value;
  }
  const last = keys[keys.length - 1];
  if (time >= last.time) {
    return last.value;
  }
  for (let index = 0; index < keys.length - 1; index++) {
    const a = keys[index];
    const b = keys[index + 1];
    if (time >= a.time && time <= b.time) {
      if (a.hold) {
        return a.value;
      }
      const duration = Math.max(1e-9, b.time - a.time);
      const baseT = (time - a.time) / duration;
      const eased = applyEase(baseT, a.ease);
      return a.value + (b.value - a.value) * eased;
    }
  }
  return last.value;
}

export function evalVec2Track(keys: KFVec2[], time: number): Vec2 | null {
  if (!keys.length) {
    return null;
  }
  if (time <= keys[0].time) {
    return { x: keys[0].x, y: keys[0].y };
  }
  const last = keys[keys.length - 1];
  if (time >= last.time) {
    return { x: last.x, y: last.y };
  }
  for (let index = 0; index < keys.length - 1; index++) {
    const a = keys[index];
    const b = keys[index + 1];
    if (time >= a.time && time <= b.time) {
      if (a.hold) {
        return { x: a.x, y: a.y };
      }
      const duration = Math.max(1e-9, b.time - a.time);
      const baseT = (time - a.time) / duration;
      const eased = applyEase(baseT, a.ease);
      return {
        x: a.x + (b.x - a.x) * eased,
        y: a.y + (b.y - a.y) * eased
      };
    }
  }
  return { x: last.x, y: last.y };
}

function hasHandle(anchor: Anchor, key: 'in' | 'out'): boolean {
  if (key === 'in') {
    return anchor.hinx != null || anchor.hiny != null;
  }
  return anchor.houtx != null || anchor.houty != null;
}

function blendHandle(
  from: Anchor,
  to: Anchor,
  key: 'in' | 'out',
  t: number
): { x: number | null; y: number | null } {
  const fromX = key === 'in' ? from.hinx : from.houtx;
  const fromY = key === 'in' ? from.hiny : from.houty;
  const toX = key === 'in' ? to.hinx : to.houtx;
  const toY = key === 'in' ? to.hiny : to.houty;
  const exists = hasHandle(from, key) || hasHandle(to, key);
  if (!exists) {
    return { x: null, y: null };
  }
  const resultX = (fromX ?? 0) + ((toX ?? 0) - (fromX ?? 0)) * t;
  const resultY = (fromY ?? 0) + ((toY ?? 0) - (fromY ?? 0)) * t;
  if (Math.abs(resultX) < 1e-4 && Math.abs(resultY) < 1e-4) {
    return { x: null, y: null };
  }
  return { x: resultX, y: resultY };
}

export function interpolatePathValue(from: PathValue, to: PathValue, t: number): PathValue {
  if (from.anchors.length !== to.anchors.length) {
    return t < 0.5 ? from : to;
  }
  const anchors: Anchor[] = [];
  for (let index = 0; index < from.anchors.length; index++) {
    const a = from.anchors[index];
    const b = to.anchors[index];
    const px = a.px + (b.px - a.px) * t;
    const py = a.py + (b.py - a.py) * t;
    const inHandle = blendHandle(a, b, 'in', t);
    const outHandle = blendHandle(a, b, 'out', t);
    anchors.push({
      px,
      py,
      hinx: inHandle.x,
      hiny: inHandle.y,
      houtx: outHandle.x,
      houty: outHandle.y
    });
  }
  return {
    anchors,
    closed: t < 0.5 ? from.closed : to.closed
  };
}

export function evalPathTrack(keys: KFPath[], time: number): PathValue | null {
  if (!keys.length) {
    return null;
  }
  if (time <= keys[0].time) {
    return keys[0].value;
  }
  const last = keys[keys.length - 1];
  if (time >= last.time) {
    return last.value;
  }
  for (let index = 0; index < keys.length - 1; index++) {
    const a = keys[index];
    const b = keys[index + 1];
    if (time >= a.time && time <= b.time) {
      if (a.hold) {
        return a.value;
      }
      const duration = Math.max(1e-9, b.time - a.time);
      const baseT = (time - a.time) / duration;
      return interpolatePathValue(a.value, b.value, baseT);
    }
  }
  return last.value;
}

export function evaluateAnimationTransform(
  anim: AnimFile | undefined | null,
  shapeId: string,
  time: number,
  base: AnimTransform
): AnimTransform {
  if (!anim) {
    return base;
  }
  const shapeAnim = anim.anims[shapeId];
  if (!shapeAnim) {
    return base;
  }
  const position = evalVec2Track(shapeAnim.tracks.position, time) ?? base.position;
  const scale = evalVec2Track(shapeAnim.tracks.scale, time) ?? base.scale;
  const rotation = evalNumberTrack(shapeAnim.tracks.rotation, time) ?? base.rotation;
  return { position, scale, rotation };
}

export function blendTransforms(from: AnimTransform, to: AnimTransform, t: number): AnimTransform {
  const factor = clamp01(t);
  return {
    position: {
      x: from.position.x + (to.position.x - from.position.x) * factor,
      y: from.position.y + (to.position.y - from.position.y) * factor
    },
    scale: {
      x: from.scale.x + (to.scale.x - from.scale.x) * factor,
      y: from.scale.y + (to.scale.y - from.scale.y) * factor
    },
    rotation: from.rotation + (to.rotation - from.rotation) * factor
  };
}
