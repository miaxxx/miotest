import { GeneratedAnimDB, AnimFile, AnimTransform, ShapeStyle, PathValue, Vec2, evalPathTrack, evaluateAnimationTransform, blendTransforms, interpolatePathValue } from '../runtime/GeneratedAnim';
import { GeneratedMachineDB, GeneratedMachine, MachineDef, MachineTransition, MachinePreview } from '../runtime/GeneratedMachine';
import { GeneratedGradientDB, GradientDef, GradientUnits } from '../runtime/GeneratedGradients';
import { clamp01 } from '../runtime/GeneratedEase';

const DOC_WIDTH = 1920.0;
const DOC_HEIGHT = 1080.0;
const SHOW_PIVOT_DOT = true;
const SHOW_BOUNDS = false;

interface CanvasGradientBrush {
  addColorStop(offset: number, color: string): void;
}

interface CanvasDimensions {
  width?: number;
  height?: number;
}

interface CanvasRenderingContext2D {
  canvas?: CanvasDimensions;
  width?: number;
  height?: number;
  save(): void;
  restore(): void;
  clearRect(x: number, y: number, width: number, height: number): void;
  translate(x: number, y: number): void;
  scale(x: number, y: number): void;
  strokeRect(x: number, y: number, width: number, height: number): void;
  beginPath(): void;
  moveTo(x: number, y: number): void;
  lineTo(x: number, y: number): void;
  bezierCurveTo(cp1x: number, cp1y: number, cp2x: number, cp2y: number, x: number, y: number): void;
  closePath(): void;
  fill(): void;
  stroke(): void;
  createLinearGradient(x0: number, y0: number, x1: number, y1: number): CanvasGradientBrush;
  fillStyle: string | CanvasGradientBrush;
  strokeStyle: string;
  lineWidth: number;
  rotate(angle: number): void;
  arc(x: number, y: number, radius: number, startAngle: number, endAngle: number): void;
}

type ShapeSample = {
  pathValue: PathValue;
  transform: AnimTransform;
  style: ShapeStyle;
  rotationRadians: number;
};

type Bounds = {
  minX: number;
  minY: number;
  maxX: number;
  maxY: number;
  width: number;
  height: number;
  midX: number;
  midY: number;
};

const animIndex: Record<string, AnimFile> = {};
GeneratedAnimDB.files.forEach((file) => {
  animIndex[file.id] = file;
});

function fixedDefinition(raw: MachineDef): MachineDef {
  const nodeAnim = new Map<string, string | null>();
  raw.nodes.forEach((node) => nodeAnim.set(node.id, node.animationId ?? null));
  const transitions = raw.transitions.map((transition) => {
    const fromAnim = transition.fromAnimationId ?? nodeAnim.get(transition.fromNodeId) ?? null;
    const toAnim = transition.toAnimationId ?? nodeAnim.get(transition.toNodeId) ?? null;
    return { ...transition, fromAnimationId: fromAnim, toAnimationId: toAnim };
  });
  return { ...raw, transitions };
}

@Entry
@Component
struct ContentView {
  private readonly hasDefinition: boolean = GeneratedMachineDB.machines.length > 0;
  private readonly rawDefinition: MachineDef | null = this.hasDefinition ? GeneratedMachineDB.machines[0] : null;
  private definition: MachineDef | null = this.rawDefinition ? fixedDefinition(this.rawDefinition) : null;
  private machine: GeneratedMachine | null = this.definition ? new GeneratedMachine(this.definition, GeneratedAnimDB.files) : null;
  private canvasCtx: CanvasRenderingContext2D | null = null;
  private frameTimer: number = 0;
  private lastTick: number = 0;
  private shapeSamples: ShapeSample[] = [];
  @State stateSnapshot: MachinePreview | null = this.machine ? clonePreview(this.machine.state) : null;
  @State tick: number = 0;

  aboutToAppear() {
    if (!this.machine || !this.definition) {
      return;
    }
    startIfNeeded(this.machine, this.definition);
    autoAdvanceIfEntryWithoutAnim(this.machine, this.definition);
    this.lastTick = Date.now() / 1000;
    this.updateSnapshot();
    this.startLoop();
  }

  aboutToDisappear() {
    if (this.frameTimer) {
      clearInterval(this.frameTimer);
      this.frameTimer = 0;
    }
  }

  private startLoop() {
    if (!this.machine || !this.definition) {
      return;
    }
    if (this.frameTimer) {
      clearInterval(this.frameTimer);
    }
    this.frameTimer = setInterval(() => {
      if (!this.machine || !this.definition) {
        return;
      }
      const now = Date.now() / 1000;
      const delta = Math.max(0, now - this.lastTick);
      this.lastTick = now;
      this.machine.step(delta);
      autoAdvanceIfEntryWithoutAnim(this.machine, this.definition);
      this.shapeSamples = collectShapeSamples(this.machine);
      this.updateSnapshot();
      this.tick += 1;
      this.requestDraw();
    }, 16);
  }

  private updateSnapshot() {
    if (!this.machine) {
      this.stateSnapshot = null;
      return;
    }
    this.stateSnapshot = clonePreview(this.machine.state);
  }

  private requestDraw() {
    if (this.canvasCtx) {
      drawMachinePreview(this.canvasCtx, this.shapeSamples);
    }
  }

  private resetMachine() {
    if (!this.rawDefinition) {
      return;
    }
    this.definition = fixedDefinition(this.rawDefinition);
    this.machine = new GeneratedMachine(this.definition, GeneratedAnimDB.files);
    this.shapeSamples = [];
    startIfNeeded(this.machine, this.definition);
    autoAdvanceIfEntryWithoutAnim(this.machine, this.definition);
    this.lastTick = Date.now() / 1000;
    this.updateSnapshot();
    this.requestDraw();
    this.startLoop();
  }

  private triggerPreferred() {
    if (!this.machine || !this.definition) {
      return;
    }
    triggerPreferredTransition(this.machine, this.definition);
    this.updateSnapshot();
  }

  private forceStartFirstAnim() {
    if (!this.machine || !this.definition) {
      return;
    }
    forceStartFirstAnimNode(this.machine, this.definition);
    autoAdvanceIfEntryWithoutAnim(this.machine, this.definition);
    this.updateSnapshot();
    this.requestDraw();
  }

  build() {
    if (!this.machine || !this.definition) {
      Column() {
        Text('No machine definitions generated.')
          .fontSize(16)
          .fontColor('#666666');
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#FFFFFF');
      return;
    }
    const snapshot = this.stateSnapshot;
    Column({ space: 12 }) {
      Canvas()
        .layoutWeight(1)
        .width('100%')
        .backgroundColor('#FFFFFF')
        .onReady((ctx) => {
          this.canvasCtx = ctx as unknown as CanvasRenderingContext2D;
          this.requestDraw();
        });

      if (snapshot) {
        Text('Node: ' + (snapshot.activeNodeId ?? '—') + '   ActiveAnim: ' + (snapshot.activeAnimationId ?? '—'))
          .fontSize(14)
          .fontColor('#333333');
        Text('Time: ' + snapshot.currentTime.toFixed(2) + 's   Playing: ' + (snapshot.playing ? 'yes' : 'no'))
          .fontSize(12)
          .fontColor('#666666');
      }

      Row({ space: 12 }) {
        Button('Trigger')
          .type(ButtonType.Capsule)
          .onClick(() => this.triggerPreferred());
        Button('Force Start')
          .type(ButtonType.Normal)
          .onClick(() => this.forceStartFirstAnim());
        Button('Reset')
          .type(ButtonType.Outline)
          .onClick(() => this.resetMachine());
      };
    }
    .padding({ top: 16, bottom: 16, left: 16, right: 16 })
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F8FA');
  }
}

function triggerPreferredTransition(machine: GeneratedMachine, def: MachineDef): void {
  const current = machine.state.activeNodeId;
  if (!current) {
    return;
  }
  const candidates = def.transitions.filter((transition) => transition.fromNodeId === current);
  if (!candidates.length) {
    return;
  }
  const preferred = candidates.find((transition) =>
    transition.conditions.some((condition) => condition.name === 'Trigger1')
  ) ?? candidates[0];
  machine.trigger(preferred.id);
}

function forceStartFirstAnimNode(machine: GeneratedMachine, def: MachineDef): void {
  const target = def.nodes.find((node) => node.animationId);
  if (!target) {
    return;
  }
  machine.start(target.id);
}

function startIfNeeded(machine: GeneratedMachine, def: MachineDef): void {
  if (machine.state.activeNodeId) {
    return;
  }
  const entry = def.nodes.find((node) => node.isEntry);
  if (entry) {
    machine.start(entry.id);
  }
}

function autoAdvanceIfEntryWithoutAnim(machine: GeneratedMachine, def: MachineDef): void {
  const current = machine.state.activeNodeId;
  if (!current) {
    return;
  }
  const node = def.nodes.find((item) => item.id === current);
  if (!node) {
    return;
  }
  if (node.animationId == null) {
    const edge = def.transitions.find((transition) => transition.fromNodeId === current);
    if (edge && !machine.state.transition) {
      machine.trigger(edge.id);
    }
  }
}

function collectShapeSamples(machine: GeneratedMachine): ShapeSample[] {
  const ids = currentShapeIds(machine);
  const samples: ShapeSample[] = [];
  ids.forEach((shapeId) => {
    const sample = sampleShape(machine, shapeId);
    if (sample) {
      samples.push(sample);
    }
  });
  return samples;
}

function currentShapeIds(machine: GeneratedMachine): string[] {
  const transition = machine.state.transition;
  if (transition) {
    const fromIds = transition.fromAnimationId
      ? Object.keys(animIndex[transition.fromAnimationId]?.anims ?? {})
      : [];
    const toIds = transition.toAnimationId
      ? Object.keys(animIndex[transition.toAnimationId]?.anims ?? {})
      : [];
    return Array.from(new Set([...fromIds, ...toIds]));
  }
  const active = machine.state.activeAnimationId;
  if (!active) {
    return [];
  }
  const anim = animIndex[active];
  return anim ? Object.keys(anim.anims) : [];
}

function sampleShape(machine: GeneratedMachine, shapeId: string): ShapeSample | null {
  const base: AnimTransform = { position: { x: 0, y: 0 }, scale: { x: 1, y: 1 }, rotation: 0 };
  const transition = machine.state.transition;
  if (transition) {
    const fromAnim = transition.fromAnimationId ? animIndex[transition.fromAnimationId] : undefined;
    const toAnim = transition.toAnimationId ? animIndex[transition.toAnimationId] : undefined;
    const duration = Math.max(transition.durationSec, 0.0001);
    const progress = clamp01(transition.elapsed / duration);
    const fromShape = fromAnim?.anims?.[shapeId];
    const toShape = toAnim?.anims?.[shapeId];
    const fromPath = fromShape ? evalPathTrack(fromShape.tracks.path, transition.fromTime) : null;
    const toPath = toShape ? evalPathTrack(toShape.tracks.path, transition.toTime) : null;
    const fallback = fromPath ?? toPath;
    if (!fallback) {
      return null;
    }
    const mixedPath = fromPath && toPath ? interpolatePathValue(fromPath, toPath, progress) : fallback;
    const fromTf = evaluateAnimationTransform(fromAnim, shapeId, transition.fromTime, base);
    const toTf = evaluateAnimationTransform(toAnim, shapeId, transition.toTime, base);
    const tf = blendTransforms(fromTf, toTf, progress);
    const style = resolveStyle(fromShape?.style, toShape?.style);
    return { pathValue: mixedPath, transform: tf, style, rotationRadians: tf.rotation };
  }
  const activeAnimId = machine.state.activeAnimationId;
  if (!activeAnimId) {
    return null;
  }
  const activeAnim = animIndex[activeAnimId];
  if (!activeAnim) {
    return null;
  }
  const shapeAnim = activeAnim.anims[shapeId];
  if (!shapeAnim) {
    return null;
  }
  const pathValue = evalPathTrack(shapeAnim.tracks.path, machine.state.currentTime);
  if (!pathValue) {
    return null;
  }
  const tf = evaluateAnimationTransform(activeAnim, shapeId, machine.state.currentTime, base);
  const style = resolveStyle(shapeAnim.style);
  return { pathValue, transform: tf, style, rotationRadians: tf.rotation };
}

function resolveStyle(...candidates: (ShapeStyle | undefined)[]): ShapeStyle {
  const base: ShapeStyle = {
    pivot: { x: 0, y: 0 },
    strokeColorHex: null,
    strokeWidth: 0,
    opacity: 1,
    fillColorHex: null,
    fillGradientId: null,
    fillGradientStart: null,
    fillGradientEnd: null
  };
  candidates.forEach((candidate) => {
    if (!candidate) {
      return;
    }
    if (candidate.strokeColorHex !== undefined) {
      base.strokeColorHex = candidate.strokeColorHex;
    }
    if (candidate.fillColorHex !== undefined) {
      base.fillColorHex = candidate.fillColorHex;
    }
    if (candidate.fillGradientId !== undefined) {
      base.fillGradientId = candidate.fillGradientId;
    }
    if (candidate.fillGradientStart) {
      base.fillGradientStart = { ...candidate.fillGradientStart };
    }
    if (candidate.fillGradientEnd) {
      base.fillGradientEnd = { ...candidate.fillGradientEnd };
    }
    if (candidate.strokeWidth !== undefined) {
      base.strokeWidth = candidate.strokeWidth;
    }
    if (candidate.opacity !== undefined) {
      base.opacity = candidate.opacity;
    }
    if (candidate.pivot) {
      base.pivot = { ...candidate.pivot };
    }
  });
  return base;
}

function computePathBounds(value: PathValue): Bounds | null {
  if (!value.anchors.length) {
    return null;
  }
  let minX = Number.POSITIVE_INFINITY;
  let minY = Number.POSITIVE_INFINITY;
  let maxX = Number.NEGATIVE_INFINITY;
  let maxY = Number.NEGATIVE_INFINITY;
  value.anchors.forEach((anchor) => {
    minX = Math.min(minX, anchor.px);
    minY = Math.min(minY, anchor.py);
    maxX = Math.max(maxX, anchor.px);
    maxY = Math.max(maxY, anchor.py);
    if (anchor.hinx != null) {
      minX = Math.min(minX, anchor.px + anchor.hinx);
      maxX = Math.max(maxX, anchor.px + anchor.hinx);
    }
    if (anchor.hiny != null) {
      minY = Math.min(minY, anchor.py + anchor.hiny);
      maxY = Math.max(maxY, anchor.py + anchor.hiny);
    }
    if (anchor.houtx != null) {
      minX = Math.min(minX, anchor.px + anchor.houtx);
      maxX = Math.max(maxX, anchor.px + anchor.houtx);
    }
    if (anchor.houty != null) {
      minY = Math.min(minY, anchor.py + anchor.houty);
      maxY = Math.max(maxY, anchor.py + anchor.houty);
    }
  });
  if (!Number.isFinite(minX) || !Number.isFinite(minY) || !Number.isFinite(maxX) || !Number.isFinite(maxY)) {
    return null;
  }
  const width = Math.max(0, maxX - minX);
  const height = Math.max(0, maxY - minY);
  return {
    minX,
    minY,
    maxX,
    maxY,
    width,
    height,
    midX: (minX + maxX) * 0.5,
    midY: (minY + maxY) * 0.5
  };
}

function localGradientPoints(
  value: PathValue,
  style: ShapeStyle,
  gradient: GradientDef | undefined,
  rotationRadians: number
): { start: Vec2; end: Vec2 } {
  if (style.fillGradientStart && style.fillGradientEnd) {
    return { start: style.fillGradientStart, end: style.fillGradientEnd };
  }
  const bounds = computePathBounds(value);
  if (gradient) {
    if (gradient.units === GradientUnits.ObjectBoundingBox && bounds && (bounds.width > 0 || bounds.height > 0)) {
      return {
        start: {
          x: bounds.minX + gradient.start.x * bounds.width,
          y: bounds.minY + gradient.start.y * bounds.height
        },
        end: {
          x: bounds.minX + gradient.end.x * bounds.width,
          y: bounds.minY + gradient.end.y * bounds.height
        }
      };
    }
    if (gradient.units === GradientUnits.UserSpaceOnUse) {
      return { start: { ...gradient.start }, end: { ...gradient.end } };
    }
  }
  const cx = bounds ? bounds.midX : 0;
  const cy = bounds ? bounds.midY : 0;
  const radius = bounds ? Math.max(Math.hypot(bounds.width, bounds.height) * 0.5, 0.5) : 0.5;
  const angleDeg = (gradient?.angle ?? 0) + (rotationRadians * 180) / Math.PI;
  const angle = (angleDeg * Math.PI) / 180;
  const dx = Math.cos(angle);
  const dy = Math.sin(angle);
  return {
    start: { x: cx - dx * radius, y: cy - dy * radius },
    end: { x: cx + dx * radius, y: cy + dy * radius }
  };
}

function drawMachinePreview(ctx: CanvasRenderingContext2D, samples: ShapeSample[]): void {
  const canvasMetrics = ctx.canvas ?? {};
  const width = canvasMetrics.width ?? ctx.width ?? 0;
  const height = canvasMetrics.height ?? ctx.height ?? 0;
  if (!width || !height) {
    return;
  }
  ctx.save();
  ctx.clearRect(0, 0, width, height);
  const scale = Math.max(Math.min(width / DOC_WIDTH, height / DOC_HEIGHT), 1e-6);
  const offsetX = (width - DOC_WIDTH * scale) * 0.5;
  const offsetY = (height - DOC_HEIGHT * scale) * 0.5;
  ctx.translate(offsetX, offsetY);
  ctx.scale(scale, scale);
  ctx.strokeStyle = 'rgba(0,0,0,0.2)';
  ctx.lineWidth = 1;
  ctx.strokeRect(0, 0, DOC_WIDTH, DOC_HEIGHT);
  samples.forEach((sample) => drawShapeSample(ctx, sample));
  ctx.restore();
}

function drawShapeSample(ctx: CanvasRenderingContext2D, sample: ShapeSample): void {
  const style = sample.style;
  const pivot = { x: style.pivot.x, y: style.pivot.y };
  const fillOpacity = clamp01(style.opacity);
  ctx.save();
  ctx.translate(sample.transform.position.x, sample.transform.position.y);
  ctx.translate(pivot.x, pivot.y);
  ctx.scale(sample.transform.scale.x, sample.transform.scale.y);
  ctx.translate(-pivot.x, -pivot.y);
  ctx.translate(pivot.x, pivot.y);
  ctx.rotate(sample.rotationRadians);
  ctx.translate(-pivot.x, -pivot.y);
  drawPath(ctx, sample.pathValue);
  const gradient = style.fillGradientId ? GeneratedGradientDB.gradients[style.fillGradientId] : undefined;
  if (gradient && gradient.stops.length) {
    const pair = localGradientPoints(sample.pathValue, style, gradient, sample.rotationRadians);
    let start = pair.start;
    let end = pair.end;
    if (Math.abs(start.x - end.x) < 1e-4 && Math.abs(start.y - end.y) < 1e-4) {
      end = { x: end.x + 0.001, y: end.y };
    }
    const brush = ctx.createLinearGradient(start.x, start.y, end.x, end.y);
    gradient.stops.forEach((stop) => {
      const stopOpacity = clamp01(fillOpacity * stop.opacity);
      brush.addColorStop(stop.offset, colorFromHex(stop.colorHex, stopOpacity));
    });
    ctx.fillStyle = brush;
    ctx.fill();
  } else if (style.fillColorHex) {
    ctx.fillStyle = colorFromHex(style.fillColorHex, fillOpacity);
    ctx.fill();
  }
  if (style.strokeWidth > 0 && style.strokeColorHex) {
    ctx.lineWidth = Math.max(0.25, style.strokeWidth);
    ctx.strokeStyle = colorFromHex(style.strokeColorHex, fillOpacity);
    ctx.stroke();
  }
  if (SHOW_PIVOT_DOT) {
    ctx.beginPath();
    ctx.fillStyle = 'rgba(255,0,0,0.9)';
    ctx.arc(pivot.x, pivot.y, 3, 0, Math.PI * 2);
    ctx.fill();
  }
  if (SHOW_BOUNDS) {
    const bounds = computePathBounds(sample.pathValue);
    if (bounds) {
      ctx.strokeStyle = 'rgba(255,152,0,0.6)';
      ctx.lineWidth = 0.75;
      ctx.strokeRect(bounds.minX, bounds.minY, bounds.width, bounds.height);
    }
  }
  ctx.restore();
}

function drawPath(ctx: CanvasRenderingContext2D, value: PathValue): void {
  if (!value.anchors.length) {
    return;
  }
  const anchors = value.anchors;
  ctx.beginPath();
  ctx.moveTo(anchors[0].px, anchors[0].py);
  for (let index = 1; index < anchors.length; index++) {
    const previous = anchors[index - 1];
    const current = anchors[index];
    const hasCurve =
      previous.houtx != null || previous.houty != null || current.hinx != null || current.hiny != null;
    if (hasCurve) {
      const c1x = previous.px + (previous.houtx ?? 0);
      const c1y = previous.py + (previous.houty ?? 0);
      const c2x = current.px + (current.hinx ?? 0);
      const c2y = current.py + (current.hiny ?? 0);
      ctx.bezierCurveTo(c1x, c1y, c2x, c2y, current.px, current.py);
    } else {
      ctx.lineTo(current.px, current.py);
    }
  }
  if (value.closed && anchors.length > 1) {
    const last = anchors[anchors.length - 1];
    const first = anchors[0];
    const hasCurve = last.houtx != null || last.houty != null || first.hinx != null || first.hiny != null;
    if (hasCurve) {
      const c1x = last.px + (last.houtx ?? 0);
      const c1y = last.py + (last.houty ?? 0);
      const c2x = first.px + (first.hinx ?? 0);
      const c2y = first.py + (first.hiny ?? 0);
      ctx.bezierCurveTo(c1x, c1y, c2x, c2y, first.px, first.py);
    } else {
      ctx.lineTo(first.px, first.py);
    }
    ctx.closePath();
  }
}

function colorFromHex(hex: string, opacity: number): string {
  let cleaned = hex.trim();
  if (cleaned.startsWith('#')) {
    cleaned = cleaned.slice(1);
  }
  if (cleaned.length === 3 || cleaned.length === 4) {
    cleaned = cleaned
      .split('')
      .map((ch) => ch + ch)
      .join('');
  }
  if (cleaned.length !== 6 && cleaned.length !== 8) {
    return 'rgba(255,165,0,' + clamp01(opacity).toFixed(3) + ')';
  }
  const value = parseInt(cleaned, 16);
  let r: number;
  let g: number;
  let b: number;
  let baseAlpha = 1;
  if (cleaned.length === 8) {
    baseAlpha = ((value >> 24) & 0xff) / 255;
    r = (value >> 16) & 0xff;
    g = (value >> 8) & 0xff;
    b = value & 0xff;
  } else {
    r = (value >> 16) & 0xff;
    g = (value >> 8) & 0xff;
    b = value & 0xff;
  }
  const alpha = clamp01(baseAlpha * opacity);
  return 'rgba(' + r + ',' + g + ',' + b + ',' + alpha.toFixed(3) + ')';
}

function clonePreview(state: MachinePreview): MachinePreview {
  return {
    machineId: state.machineId,
    activeNodeId: state.activeNodeId,
    activeAnimationId: state.activeAnimationId,
    activeAnimationDuration: state.activeAnimationDuration,
    activeAnimationLoop: state.activeAnimationLoop,
    currentTime: state.currentTime,
    playing: state.playing,
    transition: state.transition ? { ...state.transition } : null
  };
}
