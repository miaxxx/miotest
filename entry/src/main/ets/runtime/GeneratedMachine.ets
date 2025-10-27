import { AnimFile } from './GeneratedAnim';

export interface MachineCondition {
  id: string;
  name: string | null;
}

export interface MachineTransition {
  id: string;
  fromNodeId: string;
  toNodeId: string;
  conditions: MachineCondition[];
  transitionSpeedMs: number;
  fromAnimationId: string | null;
  toAnimationId: string | null;
}

export interface MachineNode {
  id: string;
  animationId: string | null;
  label: string | null;
  x: number;
  y: number;
  isEntry: boolean;
}

export interface MachineRigger {
  defaultTransitionSpeedMs: number;
  enabled: boolean;
}

export interface MachineDef {
  id: string;
  name: string;
  nodes: MachineNode[];
  transitions: MachineTransition[];
  rigger: MachineRigger;
}

export interface MachineDatabase {
  machines: MachineDef[];
}

export const GeneratedMachineDB: MachineDatabase = {
  machines: [
    {
      id: 'state-machine-demo',
      name: 'Demo Machine',
      nodes: [
        {
          id: 'node-entry',
          animationId: null,
          label: 'Entry',
          x: 100,
          y: 60,
          isEntry: true
        },
        {
          id: 'node-idle',
          animationId: 'ce2958a2-ff87-4210-940b-c29f34570120',
          label: 'Idle',
          x: 360,
          y: 60,
          isEntry: false
        },
        {
          id: 'node-move',
          animationId: 'c98502cd-f1a8-4a1c-998b-1ab4a2b7ce98',
          label: 'Move',
          x: 620,
          y: 60,
          isEntry: false
        }
      ],
      transitions: [
        {
          id: 'transition-entry-idle',
          fromNodeId: 'node-entry',
          toNodeId: 'node-idle',
          conditions: [],
          transitionSpeedMs: 600,
          fromAnimationId: null,
          toAnimationId: 'ce2958a2-ff87-4210-940b-c29f34570120'
        },
        {
          id: 'transition-idle-move',
          fromNodeId: 'node-idle',
          toNodeId: 'node-move',
          conditions: [{ id: 'condition-trigger', name: 'Trigger1' }],
          transitionSpeedMs: 600,
          fromAnimationId: 'ce2958a2-ff87-4210-940b-c29f34570120',
          toAnimationId: 'c98502cd-f1a8-4a1c-998b-1ab4a2b7ce98'
        },
        {
          id: 'transition-move-idle',
          fromNodeId: 'node-move',
          toNodeId: 'node-idle',
          conditions: [{ id: 'condition-trigger-back', name: 'Trigger1' }],
          transitionSpeedMs: 650,
          fromAnimationId: 'c98502cd-f1a8-4a1c-998b-1ab4a2b7ce98',
          toAnimationId: 'ce2958a2-ff87-4210-940b-c29f34570120'
        }
      ],
      rigger: {
        defaultTransitionSpeedMs: 600,
        enabled: true
      }
    }
  ]
};

const FALLBACK_TRANSITION_SPEED_MS = 600.0;

export interface TransitionRuntime {
  transitionId: string;
  fromNodeId: string;
  toNodeId: string;
  fromAnimationId: string | null;
  toAnimationId: string | null;
  elapsed: number;
  durationSec: number;
  fromTime: number;
  toTime: number;
}

export interface MachinePreview {
  machineId: string;
  activeNodeId: string | null;
  activeAnimationId: string | null;
  activeAnimationDuration: number;
  activeAnimationLoop: boolean;
  currentTime: number;
  playing: boolean;
  transition: TransitionRuntime | null;
}

export class GeneratedMachine {
  public readonly definition: MachineDef;
  private readonly animIndex: Map<string, AnimFile>;
  private readonly defaultSpeedSec: number;
  public readonly state: MachinePreview;

  constructor(definition: MachineDef, animations: AnimFile[]) {
    this.definition = definition;
    this.animIndex = new Map<string, AnimFile>();
    animations.forEach((anim) => {
      this.animIndex.set(anim.id, anim);
    });
    const baseMs = definition.rigger?.defaultTransitionSpeedMs ?? FALLBACK_TRANSITION_SPEED_MS;
    this.defaultSpeedSec = Math.max(baseMs / 1000, 0.001);
    this.state = {
      machineId: definition.id,
      activeNodeId: null,
      activeAnimationId: null,
      activeAnimationDuration: 0,
      activeAnimationLoop: false,
      currentTime: 0,
      playing: false,
      transition: null
    };
  }

  public start(nodeId: string): void {
    const node = this.definition.nodes.find((item) => item.id === nodeId);
    if (!node) {
      return;
    }
    this.state.activeNodeId = node.id;
    this.state.activeAnimationId = node.animationId ?? null;
    const anim = node.animationId ? this.animIndex.get(node.animationId) : undefined;
    if (anim) {
      this.state.activeAnimationDuration = anim.duration;
      this.state.activeAnimationLoop = anim.loop;
      this.state.playing = true;
    } else {
      this.state.activeAnimationDuration = 0;
      this.state.activeAnimationLoop = false;
      this.state.playing = false;
    }
    this.state.currentTime = 0;
    this.state.transition = null;
  }

  public trigger(transitionId: string): void {
    const activeNode = this.state.activeNodeId;
    if (!activeNode || this.state.transition) {
      return;
    }
    const transition = this.definition.transitions.find(
      (edge) => edge.id === transitionId && edge.fromNodeId === activeNode
    );
    if (!transition) {
      return;
    }
    const fromAnimId =
      transition.fromAnimationId ??
      this.state.activeAnimationId ??
      this.definition.nodes.find((node) => node.id === transition.fromNodeId)?.animationId ??
      null;
    const toAnimId =
      transition.toAnimationId ??
      this.definition.nodes.find((node) => node.id === transition.toNodeId)?.animationId ??
      null;
    const speedMsCandidate =
      transition.transitionSpeedMs > 0 ? transition.transitionSpeedMs : this.definition.rigger?.defaultTransitionSpeedMs;
    const speedMs = speedMsCandidate && speedMsCandidate > 0 ? speedMsCandidate : FALLBACK_TRANSITION_SPEED_MS;
    const duration = Math.max(speedMs / 1000, 0.001);
    this.state.transition = {
      transitionId: transition.id,
      fromNodeId: transition.fromNodeId,
      toNodeId: transition.toNodeId,
      fromAnimationId: fromAnimId,
      toAnimationId: toAnimId,
      elapsed: 0,
      durationSec: duration,
      fromTime: this.state.currentTime,
      toTime: 0
    };
    this.state.playing = true;
  }

  public step(delta: number): void {
    if (!this.state.playing) {
      return;
    }
    const activeTransition = this.state.transition;
    if (activeTransition) {
      const fromAnim = activeTransition.fromAnimationId
        ? this.animIndex.get(activeTransition.fromAnimationId)
        : undefined;
      const toAnim = activeTransition.toAnimationId ? this.animIndex.get(activeTransition.toAnimationId) : undefined;
      activeTransition.elapsed += delta;
      activeTransition.fromTime = this.advance(activeTransition.fromTime, delta, fromAnim);
      activeTransition.toTime = this.advance(activeTransition.toTime, delta, toAnim);
      const progress =
        activeTransition.durationSec > 0
          ? Math.min(1, activeTransition.elapsed / activeTransition.durationSec)
          : 1;
      if (progress >= 1) {
        this.state.activeNodeId = activeTransition.toNodeId;
        this.state.activeAnimationId = activeTransition.toAnimationId ?? null;
        if (toAnim) {
          this.state.activeAnimationDuration = toAnim.duration;
          this.state.activeAnimationLoop = toAnim.loop;
          this.state.currentTime = activeTransition.toTime;
          this.state.playing = toAnim.loop || this.state.currentTime < toAnim.duration;
        } else {
          this.state.activeAnimationDuration = 0;
          this.state.activeAnimationLoop = false;
          this.state.currentTime = 0;
          this.state.playing = false;
        }
        this.state.transition = null;
      } else {
        this.state.currentTime = activeTransition.fromTime;
      }
      return;
    }

    const anim = this.state.activeAnimationId ? this.animIndex.get(this.state.activeAnimationId) : undefined;
    if (!anim) {
      this.state.playing = false;
      return;
    }
    this.state.currentTime = this.advance(this.state.currentTime, delta, anim);
    this.state.activeAnimationDuration = anim.duration;
    this.state.activeAnimationLoop = anim.loop;
    this.state.playing = anim.loop || this.state.currentTime < anim.duration;
  }

  private advance(time: number, delta: number, anim: AnimFile | undefined): number {
    if (!anim) {
      return 0;
    }
    const next = time + delta;
    if (anim.loop) {
      return anim.duration > 0 ? next % anim.duration : 0;
    }
    return Math.min(next, anim.duration);
  }
}
