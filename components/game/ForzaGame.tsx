'use client';

import { useEffect, useRef, useState, useCallback } from 'react';
import * as THREE from 'three';

interface CarState {
  speed: number;
  gear: number;
  rpm: number;
  position: { x: number; z: number };
  heading: number;
  drift: number;
}

interface AICarData {
  mesh: THREE.Group;
  speed: number;
  angle: number;
  pathIndex: number;
  color: number;
}

const ROAD_POINTS: [number, number][] = [
  [0, 0], [80, 0], [160, 30], [220, 100], [240, 180],
  [200, 260], [140, 300], [60, 310], [-20, 280], [-80, 220],
  [-100, 140], [-80, 60], [-40, 10], [0, 0],
];

function createCarMesh(color: number): THREE.Group {
  const group = new THREE.Group();

  const bodyMat = new THREE.MeshLambertMaterial({ color });
  const glassMat = new THREE.MeshLambertMaterial({ color: 0x88ccff, transparent: true, opacity: 0.7 });
  const wheelMat = new THREE.MeshLambertMaterial({ color: 0x222222 });
  const rimMat = new THREE.MeshLambertMaterial({ color: 0xaaaaaa });

  // Main body
  const bodyGeo = new THREE.BoxGeometry(2.2, 0.6, 4.6);
  const body = new THREE.Mesh(bodyGeo, bodyMat);
  body.position.y = 0.6;
  group.add(body);

  // Cabin
  const cabinGeo = new THREE.BoxGeometry(1.8, 0.55, 2.4);
  const cabin = new THREE.Mesh(cabinGeo, bodyMat);
  cabin.position.set(0, 1.1, -0.2);
  group.add(cabin);

  // Windshield
  const windGeo = new THREE.BoxGeometry(1.75, 0.5, 0.1);
  const wind = new THREE.Mesh(windGeo, glassMat);
  wind.position.set(0, 1.1, 1.0);
  wind.rotation.x = 0.3;
  group.add(wind);

  // Rear window
  const rearGeo = new THREE.BoxGeometry(1.75, 0.5, 0.1);
  const rear = new THREE.Mesh(rearGeo, glassMat);
  rear.position.set(0, 1.1, -1.4);
  rear.rotation.x = -0.3;
  group.add(rear);

  // Side windows
  for (const side of [-0.9, 0.9]) {
    const sideGeo = new THREE.BoxGeometry(0.05, 0.45, 1.6);
    const sideWin = new THREE.Mesh(sideGeo, glassMat);
    sideWin.position.set(side, 1.1, -0.2);
    group.add(sideWin);
  }

  // Hood detail
  const hoodGeo = new THREE.BoxGeometry(2.0, 0.08, 1.4);
  const hood = new THREE.Mesh(hoodGeo, bodyMat);
  hood.position.set(0, 0.94, 1.3);
  group.add(hood);

  // Spoiler
  const spoilerGeo = new THREE.BoxGeometry(1.9, 0.08, 0.35);
  const spoiler = new THREE.Mesh(spoilerGeo, bodyMat);
  spoiler.position.set(0, 1.5, -2.0);
  group.add(spoiler);

  // Wheels
  const wheelPos: [number, number, number][] = [
    [1.2, 0.38, 1.5], [-1.2, 0.38, 1.5],
    [1.2, 0.38, -1.5], [-1.2, 0.38, -1.5],
  ];
  for (const [wx, wy, wz] of wheelPos) {
    const wGeo = new THREE.CylinderGeometry(0.38, 0.38, 0.3, 12);
    const wheel = new THREE.Mesh(wGeo, wheelMat);
    wheel.rotation.z = Math.PI / 2;
    wheel.position.set(wx, wy, wz);
    group.add(wheel);

    const rimGeo = new THREE.CylinderGeometry(0.22, 0.22, 0.32, 8);
    const rim = new THREE.Mesh(rimGeo, rimMat);
    rim.rotation.z = Math.PI / 2;
    rim.position.set(wx > 0 ? wx + 0.05 : wx - 0.05, wy, wz);
    group.add(rim);
  }

  // Headlights
  const lightGeo = new THREE.BoxGeometry(0.4, 0.18, 0.05);
  const lightMat = new THREE.MeshLambertMaterial({ color: 0xffffcc, emissive: 0xffffaa });
  for (const lx of [-0.75, 0.75]) {
    const light = new THREE.Mesh(lightGeo, lightMat);
    light.position.set(lx, 0.65, 2.33);
    group.add(light);
  }

  // Taillights
  const tailMat = new THREE.MeshLambertMaterial({ color: 0xff2200, emissive: 0xaa1100 });
  for (const tx of [-0.75, 0.75]) {
    const tail = new THREE.Mesh(lightGeo, tailMat);
    tail.position.set(tx, 0.65, -2.33);
    group.add(tail);
  }

  group.castShadow = true;
  return group;
}

function buildRoad(scene: THREE.Scene): void {
  const curve = new THREE.CatmullRomCurve3(
    ROAD_POINTS.map(([x, z]) => new THREE.Vector3(x, 0.01, z)),
    true,
  );
  const points = curve.getPoints(300);

  for (let i = 0; i < points.length - 1; i++) {
    const p1 = points[i]!;
    const p2 = points[i + 1]!;
    const dir = new THREE.Vector3().subVectors(p2, p1).normalize();
    const perp = new THREE.Vector3(-dir.z, 0, dir.x);

    const w = 8;
    const geo = new THREE.BufferGeometry();
    const verts = new Float32Array([
      p1.x - perp.x * w, 0.01, p1.z - perp.z * w,
      p1.x + perp.x * w, 0.01, p1.z + perp.z * w,
      p2.x - perp.x * w, 0.01, p2.z - perp.z * w,
      p2.x + perp.x * w, 0.01, p2.z + perp.z * w,
    ]);
    geo.setAttribute('position', new THREE.BufferAttribute(verts, 3));
    geo.setIndex([0, 1, 2, 1, 3, 2]);
    geo.computeVertexNormals();
    const mat = new THREE.MeshLambertMaterial({ color: 0x333333 });
    scene.add(new THREE.Mesh(geo, mat));
  }

  // Road markings
  for (let i = 0; i < points.length - 1; i += 6) {
    const p1 = points[i]!;
    const p2 = points[Math.min(i + 3, points.length - 1)]!;
    const geo = new THREE.BufferGeometry();
    const verts = new Float32Array([
      p1.x - 0.15, 0.02, p1.z - 0.15,
      p1.x + 0.15, 0.02, p1.z + 0.15,
      p2.x - 0.15, 0.02, p2.z - 0.15,
      p2.x + 0.15, 0.02, p2.z + 0.15,
    ]);
    geo.setAttribute('position', new THREE.BufferAttribute(verts, 3));
    geo.setIndex([0, 1, 2, 1, 3, 2]);
    geo.computeVertexNormals();
    const mat = new THREE.MeshLambertMaterial({ color: 0xffffff });
    scene.add(new THREE.Mesh(geo, mat));
  }
}

function buildTerrain(scene: THREE.Scene): void {
  const geo = new THREE.PlaneGeometry(600, 600, 60, 60);
  geo.rotateX(-Math.PI / 2);

  const pos = geo.attributes['position']!;
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i);
    const z = pos.getZ(i);
    const noise =
      Math.sin(x * 0.05) * Math.cos(z * 0.05) * 2 +
      Math.sin(x * 0.12 + 1) * Math.sin(z * 0.08) * 1.5;
    pos.setY(i, noise);
  }
  pos.needsUpdate = true;
  geo.computeVertexNormals();

  const mat = new THREE.MeshLambertMaterial({ color: 0x4a7c42 });
  scene.add(new THREE.Mesh(geo, mat));
}

function buildTrees(scene: THREE.Scene): void {
  const trunkMat = new THREE.MeshLambertMaterial({ color: 0x5c3a1e });
  const leafMat = new THREE.MeshLambertMaterial({ color: 0x2d6a2d });
  const positions: [number, number][] = [];

  for (let i = 0; i < 180; i++) {
    let x: number, z: number;
    let tooClose: boolean;
    let attempts = 0;
    do {
      x = (Math.random() - 0.5) * 500;
      z = (Math.random() - 0.5) * 500;
      tooClose = ROAD_POINTS.some(([rx, rz]) => Math.hypot(x - rx, z - rz) < 20);
      attempts++;
    } while (tooClose && attempts < 20);

    positions.push([x, z]);
    const h = 3 + Math.random() * 4;
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.3, h, 6), trunkMat);
    trunk.position.set(x, h / 2, z);
    scene.add(trunk);

    const leaves = new THREE.Mesh(new THREE.ConeGeometry(2 + Math.random(), h * 0.8, 7), leafMat);
    leaves.position.set(x, h + 1, z);
    scene.add(leaves);
  }
}

function buildMountains(scene: THREE.Scene): void {
  const mat = new THREE.MeshLambertMaterial({ color: 0x7a7a8a });
  const snowMat = new THREE.MeshLambertMaterial({ color: 0xeeeeff });

  const peakData: [number, number, number, number][] = [
    [250, 0, 250, 80], [-250, 0, 250, 70], [250, 0, -250, 90],
    [-250, 0, -250, 75], [300, 0, 0, 60], [0, 0, 300, 65],
  ];
  for (const [x, y, z, h] of peakData) {
    const r = 50 + Math.random() * 30;
    const mountain = new THREE.Mesh(new THREE.ConeGeometry(r, h, 8), mat);
    mountain.position.set(x, y, z);
    scene.add(mountain);

    const snow = new THREE.Mesh(new THREE.ConeGeometry(r * 0.3, h * 0.3, 8), snowMat);
    snow.position.set(x, y + h * 0.4, z);
    scene.add(snow);
  }
}

function buildBuildings(scene: THREE.Scene): void {
  const colors = [0xccaa88, 0x998877, 0xbbbbcc, 0xddccbb];
  const roofMat = new THREE.MeshLambertMaterial({ color: 0x884422 });

  const buildingPositions: [number, number][] = [
    [50, 50], [60, 60], [70, 45], [55, 75],
    [-50, 50], [-60, 60], [-45, 70],
    [100, -50], [110, -40], [95, -60],
  ];
  for (const [bx, bz] of buildingPositions) {
    const w = 6 + Math.random() * 8;
    const h = 8 + Math.random() * 20;
    const d = 6 + Math.random() * 8;
    const mat = new THREE.MeshLambertMaterial({ color: colors[Math.floor(Math.random() * colors.length)]! });
    const building = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);
    building.position.set(bx, h / 2, bz);
    scene.add(building);

    const roof = new THREE.Mesh(new THREE.ConeGeometry(Math.max(w, d) * 0.7, 3, 4), roofMat);
    roof.position.set(bx, h + 1.5, bz);
    scene.add(roof);
  }
}

function buildSky(scene: THREE.Scene, renderer: THREE.WebGLRenderer): void {
  scene.background = new THREE.Color(0x87ceeb);
  scene.fog = new THREE.Fog(0x87ceeb, 100, 400);

  // Sun glow
  const sunGeo = new THREE.SphereGeometry(8, 16, 16);
  const sunMat = new THREE.MeshBasicMaterial({ color: 0xffffaa });
  const sun = new THREE.Mesh(sunGeo, sunMat);
  sun.position.set(150, 100, -200);
  scene.add(sun);
}

function getPathPosition(t: number): THREE.Vector3 {
  const curve = new THREE.CatmullRomCurve3(
    ROAD_POINTS.map(([x, z]) => new THREE.Vector3(x, 0, z)),
    true,
  );
  return curve.getPoint(((t % 1) + 1) % 1);
}

export default function ForzaGame() {
  const mountRef = useRef<HTMLDivElement>(null);
  const stateRef = useRef({
    keys: new Set<string>(),
    carPos: new THREE.Vector3(0, 0.4, 0),
    carAngle: 0,
    carSpeed: 0,
    carLateral: 0,
    gear: 1,
    rpm: 800,
    drift: 0,
    wheelRot: 0,
    camPos: new THREE.Vector3(0, 8, -15),
    aiCars: [] as AICarData[],
    particleSystem: null as THREE.Points | null,
    particles: [] as { pos: THREE.Vector3; vel: THREE.Vector3; life: number }[],
  });
  const [hud, setHud] = useState<CarState>({
    speed: 0, gear: 1, rpm: 800, position: { x: 0, z: 0 }, heading: 0, drift: 0,
  });
  const animRef = useRef<number>(0);

  const handleKey = useCallback((e: KeyboardEvent, down: boolean) => {
    if (down) stateRef.current.keys.add(e.key);
    else stateRef.current.keys.delete(e.key);
    e.preventDefault();
  }, []);

  useEffect(() => {
    if (!mountRef.current) return;
    const el = mountRef.current;

    // Renderer
    const renderer = new THREE.WebGLRenderer({ antialias: true });
    renderer.setPixelRatio(window.devicePixelRatio);
    renderer.setSize(el.clientWidth, el.clientHeight);
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    el.appendChild(renderer.domElement);

    // Scene
    const scene = new THREE.Scene();
    buildSky(scene, renderer);

    // Lighting
    const ambient = new THREE.AmbientLight(0xffeedd, 0.6);
    scene.add(ambient);
    const sun = new THREE.DirectionalLight(0xfff5e0, 1.2);
    sun.position.set(150, 100, -200);
    sun.castShadow = true;
    sun.shadow.mapSize.set(2048, 2048);
    sun.shadow.camera.near = 0.5;
    sun.shadow.camera.far = 600;
    sun.shadow.camera.left = -200;
    sun.shadow.camera.right = 200;
    sun.shadow.camera.top = 200;
    sun.shadow.camera.bottom = -200;
    scene.add(sun);

    // World
    buildTerrain(scene);
    buildRoad(scene);
    buildTrees(scene);
    buildMountains(scene);
    buildBuildings(scene);

    // Player car
    const playerCar = createCarMesh(0xe8200a);
    playerCar.position.copy(stateRef.current.carPos);
    scene.add(playerCar);

    // AI cars
    const aiColors = [0x1a6fd4, 0xf5a623, 0x7ed321, 0x9b59b6, 0x1abc9c];
    for (let i = 0; i < 5; i++) {
      const mesh = createCarMesh(aiColors[i % aiColors.length]!);
      const t = i / 5;
      const startPos = getPathPosition(t);
      mesh.position.set(startPos.x, 0.4, startPos.z);
      scene.add(mesh);
      stateRef.current.aiCars.push({
        mesh,
        speed: 0.25 + Math.random() * 0.15,
        angle: 0,
        pathIndex: t,
        color: aiColors[i % aiColors.length]!,
      });
    }

    // Particle system for tire smoke
    const pGeo = new THREE.BufferGeometry();
    const pCount = 200;
    const pPos = new Float32Array(pCount * 3);
    pGeo.setAttribute('position', new THREE.BufferAttribute(pPos, 3));
    const pMat = new THREE.PointsMaterial({ color: 0xaaaaaa, size: 0.4, transparent: true, opacity: 0.5 });
    const particles = new THREE.Points(pGeo, pMat);
    scene.add(particles);
    stateRef.current.particleSystem = particles;

    // Camera
    const camera = new THREE.PerspectiveCamera(70, el.clientWidth / el.clientHeight, 0.1, 600);
    camera.position.set(0, 8, -15);
    camera.lookAt(0, 0, 0);

    // Controls
    window.addEventListener('keydown', (e) => handleKey(e, true));
    window.addEventListener('keyup', (e) => handleKey(e, false));

    // Touch controls state
    const touchState = { left: false, right: false, gas: false, brake: false };

    // Resize
    const onResize = () => {
      renderer.setSize(el.clientWidth, el.clientHeight);
      camera.aspect = el.clientWidth / el.clientHeight;
      camera.updateProjectionMatrix();
    };
    window.addEventListener('resize', onResize);

    // Game loop
    let lastTime = performance.now();
    let hudTimer = 0;

    function animate() {
      animRef.current = requestAnimationFrame(animate);
      const now = performance.now();
      const dt = Math.min((now - lastTime) / 1000, 0.05);
      lastTime = now;
      hudTimer += dt;

      const s = stateRef.current;
      const keys = s.keys;

      // Car physics
      const maxSpeed = 45;
      const acceleration = 18;
      const braking = 30;
      const friction = 8;
      const turnSpeed = 1.8;
      const driftFactor = 0.85;

      const gas = keys.has('ArrowUp') || keys.has('w') || keys.has('W');
      const brake = keys.has('ArrowDown') || keys.has('s') || keys.has('S');
      const left = keys.has('ArrowLeft') || keys.has('a') || keys.has('A');
      const right = keys.has('ArrowRight') || keys.has('d') || keys.has('D');
      const handbrake = keys.has(' ');

      // Acceleration
      if (gas) s.carSpeed += acceleration * dt;
      else if (brake && s.carSpeed > 0) s.carSpeed -= braking * dt;
      else s.carSpeed -= friction * dt;

      if (brake && s.carSpeed < 0) s.carSpeed += friction * dt;
      if (!gas && !brake) {
        if (Math.abs(s.carSpeed) < 0.5) s.carSpeed = 0;
      }

      s.carSpeed = Math.max(-10, Math.min(maxSpeed, s.carSpeed));

      // Steering
      const speedNorm = Math.abs(s.carSpeed) / maxSpeed;
      const turnAmount = turnSpeed * dt * Math.sign(s.carSpeed) * (0.4 + 0.6 * speedNorm);

      if (left) s.carAngle += turnAmount;
      if (right) s.carAngle -= turnAmount;

      // Drift
      if (handbrake && Math.abs(s.carSpeed) > 5) {
        s.drift = Math.min(1, s.drift + dt * 3);
        s.carLateral += (left ? 1 : right ? -1 : 0) * 15 * dt;
      } else {
        s.drift = Math.max(0, s.drift - dt * 2);
        s.carLateral *= Math.pow(driftFactor, dt * 60);
      }

      // Move car
      const moveDir = new THREE.Vector3(
        Math.sin(s.carAngle) + s.carLateral * 0.08,
        0,
        Math.cos(s.carAngle),
      ).normalize();
      s.carPos.addScaledVector(moveDir, s.carSpeed * dt);
      s.carPos.y = 0.4;

      // Clamp to world
      s.carPos.x = Math.max(-290, Math.min(290, s.carPos.x));
      s.carPos.z = Math.max(-290, Math.min(290, s.carPos.z));

      // Update player car mesh
      playerCar.position.copy(s.carPos);
      playerCar.rotation.y = s.carAngle;

      // Wheel rotation
      s.wheelRot += s.carSpeed * dt * 1.5;
      playerCar.children.forEach((child, i) => {
        if (i >= 10 && i <= 13) child.rotation.x = s.wheelRot;
      });

      // Slight body lean
      playerCar.rotation.z = (left ? 1 : right ? -1 : 0) * Math.min(0.06, speedNorm * 0.1);
      playerCar.rotation.x = (gas ? -1 : brake ? 1 : 0) * Math.min(0.04, speedNorm * 0.06);

      // Tire smoke particles
      if (s.drift > 0.3 || (brake && s.carSpeed > 15)) {
        for (let p = 0; p < 3; p++) {
          s.particles.push({
            pos: new THREE.Vector3(
              s.carPos.x + (Math.random() - 0.5) * 2,
              0.3,
              s.carPos.z + (Math.random() - 0.5) * 2,
            ),
            vel: new THREE.Vector3(
              (Math.random() - 0.5) * 2,
              Math.random() * 2,
              (Math.random() - 0.5) * 2,
            ),
            life: 1,
          });
        }
      }

      // Update particles
      s.particles = s.particles.filter((p) => {
        p.life -= dt * 1.5;
        p.pos.addScaledVector(p.vel, dt);
        p.vel.y -= dt * 2;
        return p.life > 0;
      });

      const pPos2 = particles.geometry.attributes['position']!;
      const arr = pPos2.array as Float32Array;
      for (let i = 0; i < pCount; i++) {
        const p = s.particles[i];
        if (p) {
          arr[i * 3] = p.pos.x;
          arr[i * 3 + 1] = p.pos.y;
          arr[i * 3 + 2] = p.pos.z;
        } else {
          arr[i * 3] = 0; arr[i * 3 + 1] = -1000; arr[i * 3 + 2] = 0;
        }
      }
      (pMat as THREE.PointsMaterial).opacity = 0.4 + s.drift * 0.4;
      pPos2.needsUpdate = true;

      // AI cars
      for (const ai of s.aiCars) {
        ai.pathIndex = (ai.pathIndex + ai.speed * dt * 0.003) % 1;
        const pos = getPathPosition(ai.pathIndex);
        const nextPos = getPathPosition((ai.pathIndex + 0.001) % 1);
        ai.mesh.position.set(pos.x, 0.4, pos.z);
        const dir = new THREE.Vector3().subVectors(nextPos, pos);
        ai.angle = Math.atan2(dir.x, dir.z);
        ai.mesh.rotation.y = ai.angle;
      }

      // Camera follow
      const camOffset = new THREE.Vector3(
        -Math.sin(s.carAngle) * 14,
        6 + Math.abs(s.carSpeed) * 0.03,
        -Math.cos(s.carAngle) * 14,
      );
      const targetCamPos = s.carPos.clone().add(camOffset);
      s.camPos.lerp(targetCamPos, dt * 6);
      camera.position.copy(s.camPos);
      const lookTarget = s.carPos.clone().add(new THREE.Vector3(
        Math.sin(s.carAngle) * 5, 1, Math.cos(s.carAngle) * 5,
      ));
      camera.lookAt(lookTarget);

      // Gear calculation
      const gearBreaks = [0, 8, 16, 25, 34, 42, 50];
      let gear = 1;
      for (let g = 0; g < gearBreaks.length - 1; g++) {
        if (s.carSpeed > gearBreaks[g]!) gear = g + 1;
      }
      s.gear = gear;

      const gearMin = gearBreaks[gear - 1]!;
      const gearMax = gearBreaks[gear]!;
      const gearRange = gearMax - gearMin;
      const rpmBase = gearRange > 0 ? (s.carSpeed - gearMin) / gearRange : 0;
      s.rpm = Math.floor(800 + rpmBase * 6200 + (gas ? 200 : 0));

      // HUD update (30fps)
      if (hudTimer > 0.033) {
        hudTimer = 0;
        setHud({
          speed: Math.round(Math.abs(s.carSpeed) * 3.6),
          gear: s.gear,
          rpm: s.rpm,
          position: { x: Math.round(s.carPos.x), z: Math.round(s.carPos.z) },
          heading: s.carAngle,
          drift: s.drift,
        });
      }

      renderer.render(scene, camera);
    }

    animate();

    return () => {
      cancelAnimationFrame(animRef.current);
      window.removeEventListener('keydown', (e) => handleKey(e, true));
      window.removeEventListener('keyup', (e) => handleKey(e, false));
      window.removeEventListener('resize', onResize);
      renderer.dispose();
      if (el.contains(renderer.domElement)) el.removeChild(renderer.domElement);
    };
  }, [handleKey]);

  const speedKmh = hud.speed;
  const rpmPct = Math.min(1, (hud.rpm - 800) / 6200);
  const speedPct = Math.min(1, speedKmh / 270);

  return (
    <div className="relative w-full h-screen bg-black overflow-hidden">
      <div ref={mountRef} className="w-full h-full" />

      {/* HUD */}
      <div className="absolute bottom-0 left-0 right-0 pointer-events-none">

        {/* Speedometer + RPM */}
        <div className="absolute bottom-6 right-6 flex flex-col items-center">
          {/* RPM bar */}
          <div className="mb-3 w-64 flex items-center gap-2">
            <span className="text-xs text-gray-400 w-10">RPM</span>
            <div className="flex-1 h-2 bg-gray-800 rounded-full overflow-hidden">
              <div
                className="h-full rounded-full transition-all duration-75"
                style={{
                  width: `${rpmPct * 100}%`,
                  background: rpmPct > 0.85 ? '#ef4444' : rpmPct > 0.65 ? '#f59e0b' : '#22c55e',
                }}
              />
            </div>
            <span className="text-xs text-gray-400 w-12 text-right">{hud.rpm}</span>
          </div>

          {/* Speedometer circle */}
          <div className="relative w-44 h-44">
            <svg className="w-full h-full -rotate-90" viewBox="0 0 100 100">
              <circle cx="50" cy="50" r="44" fill="none" stroke="#1f2937" strokeWidth="8" />
              <circle
                cx="50" cy="50" r="44"
                fill="none"
                stroke={speedKmh > 200 ? '#ef4444' : speedKmh > 120 ? '#f59e0b' : '#3b82f6'}
                strokeWidth="8"
                strokeDasharray={`${speedPct * 276.5} 276.5`}
                strokeLinecap="round"
                style={{ transition: 'stroke-dasharray 0.1s' }}
              />
            </svg>
            <div className="absolute inset-0 flex flex-col items-center justify-center">
              <div className="text-5xl font-bold text-white tabular-nums leading-none">
                {speedKmh}
              </div>
              <div className="text-xs text-gray-400 mt-1">km/h</div>
            </div>
          </div>

          {/* Gear */}
          <div className="mt-2 flex items-center gap-3">
            <span className="text-gray-500 text-sm">GEAR</span>
            <span className="text-4xl font-bold text-white">{hud.gear}</span>
          </div>
        </div>

        {/* Drift indicator */}
        {hud.drift > 0.1 && (
          <div className="absolute bottom-32 left-1/2 -translate-x-1/2">
            <div
              className="text-2xl font-black tracking-widest"
              style={{
                color: `hsl(${30 + hud.drift * 30}, 100%, 60%)`,
                textShadow: '0 0 20px currentColor',
                opacity: Math.min(1, hud.drift * 2),
              }}
            >
              DRIFT! {Math.round(hud.drift * 100)}%
            </div>
          </div>
        )}

        {/* Mini map */}
        <div className="absolute bottom-6 left-6">
          <div className="relative w-36 h-36 rounded-full overflow-hidden border-2 border-gray-600 bg-black/70">
            <svg width="144" height="144" viewBox="-130 -30 380 380">
              {/* Road path on minimap */}
              <polyline
                points={ROAD_POINTS.map(([x, z]) => `${x},${z}`).join(' ')}
                fill="none"
                stroke="#555"
                strokeWidth="12"
                strokeLinejoin="round"
              />
              {/* AI cars */}
              {stateRef.current.aiCars.map((ai, i) => (
                <circle
                  key={i}
                  cx={ai.mesh.position.x}
                  cy={ai.mesh.position.z}
                  r="5"
                  fill={`#${ai.color.toString(16).padStart(6, '0')}`}
                />
              ))}
              {/* Player */}
              <circle cx={hud.position.x} cy={hud.position.z} r="6" fill="#ff3333" />
              <polygon
                points="0,-10 6,6 -6,6"
                fill="#ff5555"
                transform={`translate(${hud.position.x}, ${hud.position.z}) rotate(${(-hud.heading * 180) / Math.PI})`}
              />
            </svg>
            <div className="absolute top-1 left-1/2 -translate-x-1/2 text-xs text-gray-400">MAP</div>
          </div>
        </div>

        {/* Controls hint */}
        <div className="absolute top-4 left-4 text-xs text-gray-500 space-y-0.5">
          <div>W / ↑ — Gas</div>
          <div>S / ↓ — Bremse</div>
          <div>A/D / ←→ — Lenken</div>
          <div>SPACE — Handbremse / Drift</div>
        </div>

        {/* Top bar */}
        <div className="absolute top-4 left-1/2 -translate-x-1/2 bg-black/60 rounded-xl px-6 py-2 text-center">
          <div className="text-lg font-bold text-white tracking-widest">FORZA HORIZON</div>
          <div className="text-xs text-blue-400">Open World Racing</div>
        </div>
      </div>
    </div>
  );
}
