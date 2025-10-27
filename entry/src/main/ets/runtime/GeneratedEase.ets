export interface Ease {
  c1x: number;
  c1y: number;
  c2x: number;
  c2y: number;
}

export function clamp01(x: number): number {
  return Math.max(0, Math.min(1, x));
}

function cubic(t: number, p0: number, p1: number, p2: number, p3: number): number {
  const u = 1 - t;
  return u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3;
}

function cubicDeriv(t: number, p0: number, p1: number, p2: number, p3: number): number {
  const u = 1 - t;
  return 3 * (p1 - p0) * u * u + 6 * (p2 - p1) * u * t + 3 * (p3 - p2) * t * t;
}

export function solveCubicBezierForX(x: number, c1x: number, c2x: number, epsilon = 1e-6): number {
  let t = clamp01(x);
  for (let i = 0; i < 6; i += 1) {
    const estimate = cubic(t, 0, c1x, c2x, 1);
    const error = estimate - x;
    if (Math.abs(error) < epsilon) {
      return t;
    }
    const deriv = cubicDeriv(t, 0, c1x, c2x, 1);
    if (Math.abs(deriv) < 1e-6) {
      break;
    }
    t = clamp01(t - error / deriv);
  }
  let lower = 0;
  let upper = 1;
  t = clamp01(x);
  for (let i = 0; i < 12; i += 1) {
    const estimate = cubic(t, 0, c1x, c2x, 1);
    if (Math.abs(estimate - x) < epsilon) {
      return t;
    }
    if (estimate > x) {
      upper = t;
    } else {
      lower = t;
    }
    t = (lower + upper) * 0.5;
  }
  return t;
}

export function applyEase(t: number, ease: Ease | null | undefined): number {
  if (!ease) {
    return clamp01(t);
  }
  const clamped = clamp01(t);
  const solved = solveCubicBezierForX(clamped, ease.c1x, ease.c2x);
  return clamp01(cubic(solved, 0, ease.c1y, ease.c2y, 1));
}

