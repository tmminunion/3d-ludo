import * as THREE from "three";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";

const loader = new GLTFLoader();

export function computeMetrics(root) {
  root.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(root);
  const size = new THREE.Vector3();
  box.getSize(size);

  let triangles = 0;
  let meshes = 0;
  const matSet = new Set();

  root.traverse((node) => {
    if (node.isMesh && node.geometry) {
      meshes += 1;
      const geo = node.geometry;
      if (geo.index) {
        triangles += Math.floor(geo.index.count / 3);
      } else if (geo.attributes.position) {
        triangles += Math.floor(geo.attributes.position.count / 3);
      }
      if (node.material) {
        const mats = Array.isArray(node.material) ? node.material : [node.material];
        mats.forEach((m) => matSet.add(m));
      }
    }
  });

  return {
    triangles,
    meshes,
    materials: matSet.size,
    bbox: {
      w: Number(size.x.toFixed(3)),
      h: Number(size.y.toFixed(3)),
      d: Number(size.z.toFixed(3)),
      ymin: Number(box.min.y.toFixed(3)),
      ymax: Number(box.max.y.toFixed(3)),
    },
  };
}

export function loadGLBFromURL(url, { scale = 1.0, rotY = 0.0 } = {}) {
  return new Promise((resolve, reject) => {
    loader.load(
      url,
      (gltf) => {
        const root = gltf.scene || new THREE.Group();
        if (scale !== 1.0) root.scale.multiplyScalar(scale);
        if (rotY !== 0.0) root.rotation.y = rotY;
        resolve({ root, metrics: computeMetrics(root) });
      },
      undefined,
      (err) => reject(err)
    );
  });
}

export function importFromFile(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      loader.parse(
        reader.result,
        "",
        (gltf) => {
          const root = gltf.scene || new THREE.Group();
          resolve({
            root,
            metrics: computeMetrics(root),
            fileInfo: {
              name: file.name,
              size_kb: Number((file.size / 1024).toFixed(1)),
            },
          });
        },
        (err) => reject(err)
      );
    };
    reader.onerror = () => reject(reader.error);
    reader.readAsArrayBuffer(file);
  });
}

/**
 * Auto-normalize imported Blender .glb to 3D Ludo standard:
 * H = 1.35, centered on X/Z, grounded at Ymin = 0.000
 */
export function autoNormalize(root, targetHeight = 1.35) {
  root.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(root);
  const size = new THREE.Vector3();
  const center = new THREE.Vector3();
  box.getSize(size);
  box.getCenter(center);

  let scaleApplied = 1.0;
  if (size.y > 0.0001) {
    scaleApplied = targetHeight / size.y;
    root.scale.multiplyScalar(scaleApplied);
  }

  root.updateMatrixWorld(true);
  const box2 = new THREE.Box3().setFromObject(root);
  const center2 = new THREE.Vector3();
  box2.getCenter(center2);

  root.position.x -= center2.x;
  root.position.z -= center2.z;
  root.position.y -= box2.min.y;
  root.updateMatrixWorld(true);

  return {
    scaleApplied: Number(scaleApplied.toFixed(4)),
    metrics: computeMetrics(root),
  };
}
