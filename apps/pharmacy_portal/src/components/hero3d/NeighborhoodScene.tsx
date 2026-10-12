import { LocalizedContent } from "../../features/localization/LocalizedContent";
import { useMemo, useRef, type RefObject } from "react";
import { Canvas, useFrame } from "@react-three/fiber";
import * as THREE from "three";

/** 알약이 따라 굴러가는 길. 브랜드의 "약 찾는 길을 잇다"를 그대로 형상화한다. */
const ROAD_POINTS = [
  new THREE.Vector3(-7, 0, 12),
  new THREE.Vector3(-2.5, 0, 5),
  new THREE.Vector3(2, 0, -1),
  new THREE.Vector3(-1.5, 0, -8),
  new THREE.Vector3(3.5, 0, -15),
];

/** 약국 핀이 설 지점(길 위 비율). 실제 서비스의 "가까운 순 3곳"에 대응한다. */
const PIN_STOPS = [0.36, 0.62, 0.85];

type SceneProps = {
  progress: RefObject<number>;
  quality: "high" | "low";
  /** 페이지 배경과 안개 색을 맞추기 위한 값. */
  fogColor: string;
};

function useRoadCurve() {
  return useMemo(
    () => new THREE.CatmullRomCurve3(ROAD_POINTS, false, "catmullrom", 0.5),
    [],
  );
}

function Road({ curve }: { curve: THREE.CatmullRomCurve3 }) {
  const geometry = useMemo(() => {
    const tube = new THREE.TubeGeometry(curve, 220, 0.9, 10, false);
    tube.scale(1, 0.06, 1); // 납작하게 눌러 길처럼 만든다.
    return tube;
  }, [curve]);

  return (
    <LocalizedContent>
      {
        <mesh geometry={geometry} position={[0, 0.02, 0]} receiveShadow>
          <meshStandardMaterial
            color="#1d2b3e"
            roughness={0.9}
            metalness={0.05}
          />
        </mesh>
      }
    </LocalizedContent>
  );
}

/** 길 가운데 점선. 굴러가는 방향을 읽히게 한다. */
function RoadDashes({ curve }: { curve: THREE.CatmullRomCurve3 }) {
  const dashes = useMemo(() => {
    const out: { position: THREE.Vector3; rotation: number }[] = [];
    for (let i = 0; i < 34; i++) {
      const t = i / 34;
      const point = curve.getPointAt(t);
      const tangent = curve.getTangentAt(t);
      out.push({
        position: new THREE.Vector3(point.x, 0.09, point.z),
        rotation: Math.atan2(tangent.x, tangent.z),
      });
    }
    return out;
  }, [curve]);

  return (
    <LocalizedContent>
      {
        <group>
          {dashes.map((dash, index) => (
            <mesh
              key={index}
              position={dash.position}
              rotation={[-Math.PI / 2, 0, -dash.rotation]}
            >
              <planeGeometry args={[0.1, 0.5]} />
              <meshBasicMaterial color="#3d5470" />
            </mesh>
          ))}
        </group>
      }
    </LocalizedContent>
  );
}

/** 저폴리 동네 블록. 모델 파일 없이 박스만 쓴다. */
function Blocks({
  curve,
  quality,
}: {
  curve: THREE.CatmullRomCurve3;
  quality: "high" | "low";
}) {
  const blocks = useMemo(() => {
    const count = quality === "high" ? 46 : 22;
    const random = seeded(7);
    const out: {
      position: [number, number, number];
      scale: [number, number, number];
    }[] = [];
    for (let i = 0; i < count; i++) {
      const t = random();
      const point = curve.getPointAt(t);
      const tangent = curve.getTangentAt(t);
      const side = random() > 0.5 ? 1 : -1;
      const away = 2.4 + random() * 4.2;
      const normal = new THREE.Vector3(-tangent.z, 0, tangent.x).multiplyScalar(
        side * away,
      );
      const height = 0.5 + random() * 2.6;
      out.push({
        position: [point.x + normal.x, height / 2, point.z + normal.z],
        scale: [0.7 + random() * 0.9, height, 0.7 + random() * 0.9],
      });
    }
    return out;
  }, [curve, quality]);

  return (
    <LocalizedContent>
      {
        <group>
          {blocks.map((block, index) => (
            <mesh
              key={index}
              position={block.position}
              scale={block.scale}
              castShadow={quality === "high"}
            >
              <boxGeometry />
              <meshStandardMaterial color="#16243a" roughness={0.85} />
            </mesh>
          ))}
        </group>
      }
    </LocalizedContent>
  );
}

/**
 * 약국 핀. 스크롤이 해당 지점을 지나야 솟아오른다.
 *
 * 세 곳이 동시에 뜨지 않고 순서대로 반응하는 편이 "문의를 보내고 응답을 받는다"는
 * 실제 흐름에 가깝다. 특정 약국을 추천하는 연출은 넣지 않는다.
 */
function Pin({
  curve,
  stop,
  progress,
}: {
  curve: THREE.CatmullRomCurve3;
  stop: number;
  progress: RefObject<number>;
}) {
  const group = useRef<THREE.Group>(null);
  const halo = useRef<THREE.Mesh>(null);

  const { position } = useMemo(() => {
    const point = curve.getPointAt(stop);
    const tangent = curve.getTangentAt(stop);
    const normal = new THREE.Vector3(-tangent.z, 0, tangent.x).multiplyScalar(
      1.9,
    );
    return {
      position: new THREE.Vector3(point.x + normal.x, 0, point.z + normal.z),
    };
  }, [curve, stop]);

  useFrame((state) => {
    if (!group.current) return;
    // 핀이 등장할 구간을 스크롤 진행도에 매핑한다.
    const appear = clamp01((progress.current - stop * 0.7) / 0.14);
    const eased = easeOutBack(appear);
    group.current.scale.setScalar(eased);
    group.current.visible = appear > 0.001;
    if (halo.current) {
      const pulse =
        1 + Math.sin(state.clock.elapsedTime * 2.4 + stop * 9) * 0.16;
      halo.current.scale.setScalar(pulse * eased);
      (halo.current.material as THREE.MeshBasicMaterial).opacity =
        0.26 * appear;
    }
  });

  return (
    <LocalizedContent>
      {
        <group ref={group} position={position}>
          <mesh
            ref={halo}
            position={[0, 0.06, 0]}
            rotation={[-Math.PI / 2, 0, 0]}
          >
            <ringGeometry args={[0.55, 0.95, 32]} />
            <meshBasicMaterial
              color="#32e3b1"
              transparent
              opacity={0.26}
              side={THREE.DoubleSide}
            />
          </mesh>
          <mesh position={[0, 0.62, 0]} rotation={[Math.PI, 0, 0]} castShadow>
            <coneGeometry args={[0.28, 0.72, 20]} />
            <meshStandardMaterial
              color="#20cfa6"
              roughness={0.35}
              metalness={0.2}
            />
          </mesh>
          <mesh position={[0, 1.12, 0]}>
            <sphereGeometry args={[0.2, 20, 20]} />
            <meshStandardMaterial
              color="#eafff8"
              emissive="#32e3b1"
              emissiveIntensity={0.55}
            />
          </mesh>
        </group>
      }
    </LocalizedContent>
  );
}

/** 길을 따라 굴러가는 알약. 로더의 알약과 같은 은유를 크게 확대한 것이다. */
function Pill({
  curve,
  progress,
}: {
  curve: THREE.CatmullRomCurve3;
  progress: RefObject<number>;
}) {
  const group = useRef<THREE.Group>(null);
  const body = useRef<THREE.Mesh>(null);
  // 호의 길이는 곡선이 바뀌지 않는 한 상수다. 프레임마다 다시 재면 안 된다.
  const length = useMemo(() => curve.getLength(), [curve]);

  useFrame(() => {
    if (!group.current) return;
    const t = clamp01(progress.current);
    const point = curve.getPointAt(t);
    const tangent = curve.getTangentAt(t);
    group.current.position.set(point.x, 0.42, point.z);
    group.current.rotation.y = Math.atan2(tangent.x, tangent.z) + Math.PI / 2;
    if (body.current) {
      // 회전각 = 이동거리 / 원주. 미끄러지지 않고 실제로 구르게 한다.
      body.current.rotation.x = (length * t) / 0.42;
    }
  });

  return (
    <LocalizedContent>
      {
        <group ref={group}>
          <mesh ref={body} castShadow>
            <capsuleGeometry args={[0.42, 0.62, 8, 24]} />
            <meshStandardMaterial
              color="#62d3ff"
              roughness={0.25}
              metalness={0.15}
            />
          </mesh>
        </group>
      }
    </LocalizedContent>
  );
}

/** 스크롤에 따라 카메라가 길 위를 따라간다. 시점 이동이 곧 서비스 흐름 설명이다. */
function CameraRig({
  curve,
  progress,
}: {
  curve: THREE.CatmullRomCurve3;
  progress: RefObject<number>;
}) {
  const target = useMemo(() => new THREE.Vector3(), []);
  const desired = useMemo(() => new THREE.Vector3(), []);

  useFrame((state) => {
    const t = clamp01(progress.current);
    const ahead = curve.getPointAt(Math.min(1, t + 0.06));
    const here = curve.getPointAt(t);

    // 초반엔 낮고 가깝게, 후반으로 갈수록 높고 넓게 — 동네 전체가 드러난다.
    const height = 1.6 + t * 6.4;
    const back = 5.2 + t * 3.2;
    const tangent = curve.getTangentAt(t);
    desired.set(here.x - tangent.x * back, height, here.z - tangent.z * back);

    state.camera.position.lerp(desired, 0.08);
    target.lerp(ahead, 0.1);
    state.camera.lookAt(target);
  });

  return null;
}

export default function NeighborhoodScene({
  progress,
  quality,
  fogColor,
}: SceneProps) {
  const curve = useRoadCurve();
  const high = quality === "high";

  return (
    <LocalizedContent>
      {
        <Canvas
          aria-hidden="true"
          dpr={high ? [1, 1.75] : 1}
          shadows={high}
          camera={{ position: [-7, 3, 18], fov: 42 }}
          gl={{ antialias: high, alpha: true }}
          style={{ width: "100%", height: "100%" }}
        >
          <fog attach="fog" args={[fogColor, 16, 42]} />
          <ambientLight intensity={0.7} />
          <directionalLight
            position={[6, 12, 6]}
            intensity={1.5}
            castShadow={high}
            shadow-mapSize={high ? 1024 : 512}
          />
          <directionalLight
            position={[-8, 5, -6]}
            intensity={0.5}
            color="#62d3ff"
          />

          <CameraRig curve={curve} progress={progress} />
          <Road curve={curve} />
          <RoadDashes curve={curve} />
          <Blocks curve={curve} quality={quality} />
          {PIN_STOPS.map((stop) => (
            <Pin key={stop} curve={curve} stop={stop} progress={progress} />
          ))}
          <Pill curve={curve} progress={progress} />
        </Canvas>
      }
    </LocalizedContent>
  );
}

function clamp01(value: number) {
  return Math.min(1, Math.max(0, value));
}

function easeOutBack(x: number) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * (x - 1) ** 3 + c1 * (x - 1) ** 2;
}

/** 새로고침할 때마다 동네 모양이 바뀌면 산만하다. 고정 시드를 쓴다. */
function seeded(seed: number) {
  let state = seed;
  return () => {
    state = (state * 1664525 + 1013904223) % 4294967296;
    return state / 4294967296;
  };
}
