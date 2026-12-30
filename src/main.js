import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import './style.css';

const WORLD_SIZE = 2048;
const CHUNKS_PER_SIDE = 8;
const CHUNK_SIZE = WORLD_SIZE / CHUNKS_PER_SIDE;
const CELLS_PER_CHUNK = 32;
const SEED = 38127;

const app = document.querySelector('#app');
const loading = document.querySelector('#loading');
const errorBox = document.querySelector('#error');

function hash2(x, z) {
  let n = Math.imul(x, 374761393) + Math.imul(z, 668265263) + SEED;
  n = Math.imul(n ^ (n >>> 13), 1274126177);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967295;
}
const smooth = t => t * t * (3 - 2 * t);
function valueNoise(x, z, scale) {
  const gx = x / scale, gz = z / scale;
  const ix = Math.floor(gx), iz = Math.floor(gz);
  const fx = smooth(gx - ix), fz = smooth(gz - iz);
  const a = hash2(ix, iz), b = hash2(ix + 1, iz);
  const c = hash2(ix, iz + 1), d = hash2(ix + 1, iz + 1);
  return THREE.MathUtils.lerp(THREE.MathUtils.lerp(a, b, fx), THREE.MathUtils.lerp(c, d, fx), fz) * 2 - 1;
}
function terrainHeight(x, z) {
  const broad = valueNoise(x, z, 570);
  const hills = valueNoise(x + 1200, z - 800, 190);
  const detail = valueNoise(x - 400, z + 900, 65);
  const ridgeBase = valueNoise(x + 2200, z - 1400, 410);
  const ridge = 1 - Math.abs(ridgeBase);
  const mountainMask = THREE.MathUtils.smoothstep(broad + ridgeBase * 0.28, 0.02, 0.68);
  const mountainMass = Math.pow(Math.max(0, ridge), 2.1) * mountainMask;
  return broad * 34 + hills * 23 + detail * 5 + mountainMass * 205 - 9;
}
function terrainColor(height, slope, x, z) {
  const variation = valueNoise(x + 300, z + 500, 42) * 0.025;
  let color;
  if (height > 175) color = new THREE.Color('#d0d0c5');
  else if (height > 112) color = new THREE.Color('#77786c');
  else if (slope > 0.72) color = new THREE.Color('#777461');
  else if (height > 55) color = new THREE.Color('#89865b');
  else if (height < -13) color = new THREE.Color('#526d43');
  else color = new THREE.Color('#63834a');
  color.offsetHSL(0, 0, variation);
  return color;
}

const scene = new THREE.Scene();
scene.background = new THREE.Color('#a8b7ad');
scene.fog = new THREE.Fog('#a8b7ad', 1250, 3600);

const camera = new THREE.PerspectiveCamera(48, innerWidth / innerHeight, 1, 6500);
camera.position.set(1180, 1250, 1450);
const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.75));
renderer.setSize(innerWidth, innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.08;
app.prepend(renderer.domElement);

scene.add(new THREE.HemisphereLight('#dce8df', '#566044', 2.0));
const sun = new THREE.DirectionalLight('#fff0d2', 2.4);
sun.position.set(-650, 1050, -450);
sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048);
sun.shadow.camera.left = -1250;
sun.shadow.camera.right = 1250;
sun.shadow.camera.top = 1250;
sun.shadow.camera.bottom = -1250;
sun.shadow.bias = -0.00018;
scene.add(sun);

const terrainMaterial = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 0 });
const chunkMeshes = [];
function buildChunk(chunkX, chunkZ) {
  const positions = [];
  const colors = [];
  const indices = [];
  const step = CHUNK_SIZE / CELLS_PER_CHUNK;
  const originX = -WORLD_SIZE / 2 + chunkX * CHUNK_SIZE;
  const originZ = -WORLD_SIZE / 2 + chunkZ * CHUNK_SIZE;
  for (let z = 0; z <= CELLS_PER_CHUNK; z++) {
    for (let x = 0; x <= CELLS_PER_CHUNK; x++) {
      const wx = originX + x * step;
      const wz = originZ + z * step;
      const y = terrainHeight(wx, wz);
      const dx = terrainHeight(wx + 2, wz) - terrainHeight(wx - 2, wz);
      const dz = terrainHeight(wx, wz + 2) - terrainHeight(wx, wz - 2);
      const slope = Math.hypot(dx, dz) / 4;
      const color = terrainColor(y, slope, wx, wz);
      positions.push(wx, y, wz);
      colors.push(color.r, color.g, color.b);
    }
  }
  for (let z = 0; z < CELLS_PER_CHUNK; z++) {
    for (let x = 0; x < CELLS_PER_CHUNK; x++) {
      const a = z * (CELLS_PER_CHUNK + 1) + x;
      const b = a + 1;
      const c = a + CELLS_PER_CHUNK + 1;
      const d = c + 1;
      indices.push(a, c, b, b, c, d);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
  geometry.setIndex(indices);
  geometry.computeVertexNormals();
  const mesh = new THREE.Mesh(geometry, terrainMaterial);
  mesh.name = `Terrain_Chunk_${chunkX}_${chunkZ}`;
  mesh.receiveShadow = true;
  scene.add(mesh);
  chunkMeshes.push(mesh);
}

for (let z = 0; z < CHUNKS_PER_SIDE; z++) {
  for (let x = 0; x < CHUNKS_PER_SIDE; x++) buildChunk(x, z);
}

const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 20, 0);
controls.enableDamping = true;
controls.dampingFactor = 0.06;
controls.minDistance = 180;
controls.maxDistance = 3300;
controls.maxPolarAngle = Math.PI * 0.47;
controls.screenSpacePanning = true;
controls.mouseButtons = { LEFT: THREE.MOUSE.PAN, MIDDLE: THREE.MOUSE.DOLLY, RIGHT: THREE.MOUSE.ROTATE };
controls.update();

document.querySelector('#reset-camera').addEventListener('click', () => {
  camera.position.set(1180, 1250, 1450);
  controls.target.set(0, 20, 0);
  controls.update();
});

const clock = new THREE.Clock();
function animate() {
  requestAnimationFrame(animate);
  controls.update();
  renderer.render(scene, camera);
}
animate();

addEventListener('resize', () => {
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(innerWidth, innerHeight);
  renderer.setPixelRatio(Math.min(devicePixelRatio, 1.75));
});

setTimeout(() => loading.classList.add('done'), 450);
setTimeout(() => loading.remove(), 1100);
console.info(`Fantasy Kingdoms terrain ready: ${WORLD_SIZE}m world, ${chunkMeshes.length} chunks, Three.js / WebGL.`);
