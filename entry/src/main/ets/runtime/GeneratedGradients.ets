import { Vec2 } from './GeneratedAnim';

export interface GradientStopDef {
  offset: number;
  colorHex: string;
  opacity: number;
}

export enum GradientUnits {
  ObjectBoundingBox = "objectBoundingBox",
  UserSpaceOnUse = "userSpaceOnUse"
}

export interface GradientDef {
  id: string;
  angle: number;
  stops: GradientStopDef[];
  start: Vec2;
  end: Vec2;
  units: GradientUnits;
}

export interface GradientDatabase {
  gradients: Record<string, GradientDef>;
}

export const GeneratedGradientDB: GradientDatabase = {
  gradients: {
    "grad-e2uhl4pp": {
        id: "grad-e2uhl4pp",
        angle: 276.509519,
        stops: [{ offset: 0.0, colorHex: "#7affad", opacity: 1.0 }, { offset: 0.97988, colorHex: "#7aa8ff", opacity: 1.0 }],
        start: { x: 0.0, y: 0.0 },
        end: { x: 1.0, y: 0.0 },
        units: GradientUnits.ObjectBoundingBox
      },
    "grad-ee21pr75": {
        id: "grad-ee21pr75",
        angle: 154.010842,
        stops: [{ offset: 0.0, colorHex: "#ffc87a", opacity: 1.0 }, { offset: 1.0, colorHex: "#ff7af4", opacity: 1.0 }],
        start: { x: 0.0, y: 0.0 },
        end: { x: 1.0, y: 0.0 },
        units: GradientUnits.ObjectBoundingBox
      }
  }
};
