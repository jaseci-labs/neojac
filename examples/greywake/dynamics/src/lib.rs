//! Rigid bodies, heightfield contacts and simulation checkpoints for the harbor.
use nalgebra::DMatrix;
use rapier3d::prelude::*;
use std::collections::BTreeMap;
use std::sync::mpsc::{channel, Receiver};

#[derive(Clone, Default)]
struct Space {
    bodies: RigidBodySet,
    colliders: ColliderSet,
    islands: IslandManager,
    broad: BroadPhaseBvh,
    narrow: NarrowPhase,
    impulse: ImpulseJointSet,
    joints: MultibodyJointSet,
    ccd: CCDSolver,
    tiles: BTreeMap<(i64, i64), ColliderHandle>,
    moving: Vec<RigidBodyHandle>,
}

impl Space {
    fn body(&mut self, key: u128, x: f32, z: f32, shape: ColliderBuilder) {
        let mobile = key < 2;
        let body = if mobile {
            RigidBodyBuilder::dynamic()
                .ccd_enabled(true)
                .can_sleep(false)
                .angular_damping(1.8)
                .linear_damping(if key == 1 { 0.8 } else { 0.0 })
        } else {
            RigidBodyBuilder::fixed()
        };
        let handle = self.bodies.insert(body.translation(vector![x, 0.0, z]));
        if mobile {
            self.moving.push(handle);
        }
        let events = if key == 0 {
            ActiveEvents::COLLISION_EVENTS
        } else {
            ActiveEvents::empty()
        };
        self.colliders.insert_with_parent(
            shape
                .user_data(key)
                .density(450.0)
                .restitution(0.12)
                .friction(0.35)
                .active_events(events),
            handle,
            &mut self.bodies,
        );
    }

    fn body_at(&self, cargo: bool) -> &RigidBody {
        &self.bodies[self.moving[cargo as usize]]
    }

    fn moving_body(&mut self, cargo: bool) -> &mut RigidBody {
        &mut self.bodies[self.moving[cargo as usize]]
    }
}

#[derive(Default)]
struct Lines(Vec<f32>);

impl DebugRenderBackend for Lines {
    fn draw_line(&mut self, _: DebugRenderObject, a: Point<Real>, b: Point<Real>, _: [f32; 4]) {
        self.0.extend_from_slice(a.coords.as_slice());
        self.0.extend_from_slice(b.coords.as_slice());
    }
}

pub struct Solver {
    live: Space,
    checkpoints: Vec<Space>,
    pipeline: PhysicsPipeline,
    events: ChannelEventCollector,
    receiver: Receiver<CollisionEvent>,
}

impl Solver {
    pub fn new() -> Self {
        let mut live = Space::default();
        live.body(0, 0.0, 21.0, ColliderBuilder::cuboid(0.61, 0.24, 1.19));
        live.body(1, 0.0, 9.0, ColliderBuilder::cuboid(0.54, 0.54, 0.54));
        live.body(2, 14.0, -13.0, ColliderBuilder::cylinder(2.0, 4.4));
        live.body(3, -33.0, 0.0, ColliderBuilder::cuboid(1.0, 3.0, 32.0));
        live.body(4, 33.0, 0.0, ColliderBuilder::cuboid(1.0, 3.0, 32.0));
        let (send, receiver) = channel();
        let events = ChannelEventCollector::new(send, channel().0);
        Self {
            live,
            checkpoints: Vec::new(),
            pipeline: PhysicsPipeline::new(),
            events,
            receiver,
        }
    }

    pub fn record(&mut self, index: i64) {
        assert_eq!(index as usize, self.checkpoints.len());
        self.checkpoints.push(self.live.clone());
    }

    pub fn fork(&mut self, count: i64) {
        self.checkpoints.truncate(count as usize);
    }

    pub fn restore(&mut self, index: i64) {
        self.live = self.checkpoints[index as usize].clone();
        self.pipeline = PhysicsPipeline::new();
        self.receiver.try_iter().for_each(drop);
    }

    pub fn position(&self, cargo: bool) -> (f64, f64, f64) {
        let p = self.live.body_at(cargo).translation();
        (p.x.into(), p.y.into(), p.z.into())
    }

    pub fn orientation(&self, cargo: bool) -> (f64, f64, f64, f64) {
        let q = self.live.body_at(cargo).rotation().quaternion();
        (q.i.into(), q.j.into(), q.k.into(), q.w.into())
    }

    pub fn velocity(&self, cargo: bool) -> (f64, f64, f64) {
        let v = self.live.body_at(cargo).linvel();
        (v.x.into(), v.y.into(), v.z.into())
    }

    pub fn spin(&self, cargo: bool) -> (f64, f64, f64) {
        let v = self.live.body_at(cargo).angvel();
        (v.x.into(), v.y.into(), v.z.into())
    }

    pub fn mass(&self, cargo: bool) -> f64 {
        self.live.body_at(cargo).mass().into()
    }

    pub fn reset(&mut self, cargo: bool) {
        let body = self.live.moving_body(cargo);
        body.reset_forces(true);
        body.reset_torques(true);
    }

    pub fn lift(&mut self, cargo: bool, x: f64, y: f64, z: f64, force: f64) {
        self.live.moving_body(cargo).add_force_at_point(
            vector![0.0, force as f32, 0.0],
            point![x as f32, y as f32, z as f32],
            true,
        );
    }

    pub fn drive(&mut self, x: f64, z: f64, torque: f64) {
        let launch = self.live.moving_body(false);
        launch.add_force(vector![x as f32, 0.0, z as f32], true);
        launch.add_torque(vector![0.0, torque as f32, 0.0], true);
    }

    pub fn contains(&self, x: i64, z: i64) -> bool {
        self.live.tiles.contains_key(&(x, z))
    }

    pub fn tile(&mut self, x: i64, z: i64, steps: i64, span: i64, samples: &[f64]) {
        let n = steps as usize + 1;
        let heights = DMatrix::from_iterator(n, n, samples.iter().map(|h| *h as f32));
        let tile = ColliderBuilder::heightfield(heights, vector![span as f32, 1.0, span as f32])
            .translation(vector![(x * span) as f32, 0.0, (z * span) as f32])
            .user_data(5);
        let handle = self.live.colliders.insert(tile);
        assert!(self.live.tiles.insert((x, z), handle).is_none());
    }

    pub fn retain(&mut self, cx: i64, cz: i64, fx: i64, fz: i64) {
        let space = &mut self.live;
        space.tiles.retain(|&(x, z), handle| {
            if ((x - cx).abs() <= 1 && (z - cz).abs() <= 1)
                || ((x - fx).abs() <= 1 && (z - fz).abs() <= 1)
            {
                return true;
            }
            space
                .colliders
                .remove(*handle, &mut space.islands, &mut space.bodies, false);
            false
        });
    }

    pub fn advance(&mut self) {
        let w = &mut self.live;
        self.pipeline.step(
            &vector![0.0, -9.81, 0.0],
            &IntegrationParameters::default(),
            &mut w.islands,
            &mut w.broad,
            &mut w.narrow,
            &mut w.bodies,
            &mut w.colliders,
            &mut w.impulse,
            &mut w.joints,
            &mut w.ccd,
            &(),
            &self.events,
        );
    }

    pub fn contact(&self) -> i64 {
        for event in self.receiver.try_iter() {
            if let CollisionEvent::Started(a, b, _) = event {
                let first = self.live.colliders[a].user_data;
                return if first == 0 {
                    self.live.colliders[b].user_data
                } else {
                    first
                } as i64;
            }
        }
        -1
    }

    pub fn bodies(&self) -> i64 {
        self.live.bodies.len() as i64
    }

    pub fn tiles(&self) -> i64 {
        self.live.tiles.len() as i64
    }

    pub fn colliders(&self) -> i64 {
        self.live.colliders.len() as i64
    }

    pub fn lines(&self) -> Vec<f32> {
        let w = &self.live;
        let mut lines = Lines::default();
        DebugRenderPipeline::default().render(
            &mut lines,
            &w.bodies,
            &w.colliders,
            &w.impulse,
            &w.joints,
            &w.narrow,
        );
        lines.0
    }
}
