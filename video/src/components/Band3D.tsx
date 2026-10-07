import React from 'react';
import {ThreeCanvas} from '@remotion/three';
import {ContactShadows, RoundedBox} from '@react-three/drei';

/**
 * The MediWrist band as a real 3D object: a soft silicone strap and a pearl
 * sensor pod with one status light. No screen, by design. Every motion is
 * passed in from the frame; nothing animates on its own.
 */
export const Band3D: React.FC<{
  width: number;
  height: number;
  spin?: number; // radians about the vertical axis
  tilt?: number; // radians toward the camera
  led?: string;
  ledPower?: number;
  shake?: number;
  sweep?: number; // a light passing over the pod, -1..2
  scale?: number;
  y?: number;
  shadow?: boolean;
}> = ({width, height, spin = 0, tilt = 0.5, led = '#5AC486', ledPower = 1, shake = 0, sweep = -1, scale = 1, y = 0, shadow = true}) => (
  <ThreeCanvas width={width} height={height} gl={{alpha: true, antialias: true}} camera={{position: [0, 0.6, 5.2], fov: 32}}>
    <ambientLight intensity={0.35} />
    <directionalLight position={[-3, 4, 4]} intensity={1.6} color="#FFFFFF" />
    <directionalLight position={[3, 1.5, -3]} intensity={1.3} color="#AEBDCC" />
    <pointLight position={[0, -1, 3]} intensity={6} distance={8} color="#DDE3EA" />
    {/* the passing highlight */}
    <pointLight position={[-3 + sweep * 3, 1.6, 2]} intensity={sweep > -0.9 && sweep < 1.9 ? 22 : 0} distance={4.5} color="#FFFFFF" />
    <group position={[shake * 0.06, y + Math.abs(shake) * 0.03, 0]} rotation={[tilt, spin, shake * 0.05]} scale={scale}>
      {/* strap: a flattened torus, wide like a silicone band */}
      <mesh scale={[1.06, 0.92, 2.5]} rotation={[0, 0, 0]}>
        <torusGeometry args={[1, 0.11, 48, 180]} />
        <meshPhysicalMaterial color="#2C2F34" roughness={0.55} metalness={0.05} clearcoat={0.3} clearcoatRoughness={0.6} sheen={0.4} sheenColor="#5A6170" />
      </mesh>
      {/* sensor pod on the outside of the strap */}
      <group position={[0, 0.92 + 0.15, 0]}>
        <RoundedBox args={[0.78, 0.2, 0.56]} radius={0.09} smoothness={6}>
          <meshPhysicalMaterial color="#ECEDF0" roughness={0.28} metalness={0} clearcoat={1} clearcoatRoughness={0.15} />
        </RoundedBox>
        {/* engraved mark: the ring */}
        <mesh position={[0.05, 0.101, 0]} rotation={[-Math.PI / 2, 0, 0]}>
          <torusGeometry args={[0.11, 0.012, 12, 48]} />
          <meshStandardMaterial color="#B8BCC6" roughness={0.6} />
        </mesh>
        {/* status light */}
        <mesh position={[-0.24, 0.1, 0]}>
          <sphereGeometry args={[0.035, 24, 24]} />
          <meshStandardMaterial color={led} emissive={led} emissiveIntensity={2.2 * ledPower} toneMapped={false} />
        </mesh>
        <pointLight position={[-0.24, 0.25, 0]} intensity={1.6 * ledPower} distance={0.9} color={led} />
      </group>
    </group>
    {shadow && <ContactShadows position={[0, -1.25 + y, 0]} opacity={0.55} scale={6} blur={2.6} far={2.5} resolution={512} color="#000000" frames={1} />}
  </ThreeCanvas>
);
