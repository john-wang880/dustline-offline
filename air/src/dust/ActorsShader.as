package dust {
    internal final class ActorsShader {
        // Eight baseline attributes. va0/1 = sRGB, emission and skin masks.
        // va2/3 and va4/5 are interpolated keyframes. va6/7 is a third
        // independently weighted sample, for lower-body gait or transitions.
        // No dynamic vc indexing, derivatives, texture lookups or AGAL2 ops.
        public static function vertex(high:Boolean = true):String {
            var ops:Array = [
                // Decode positions. Interpolate before undoing the affine bias.
                "mul vt0.xyz, va3.xyz, vc8.xxx",
                "add vt0.xyz, vt0.xyz, va2.xyz",
                "mul vt1.xyz, va5.xyz, vc8.xxx",
                "add vt1.xyz, vt1.xyz, va4.xyz",
                "mul vt2.xyz, va7.xyz, vc8.xxx",
                "add vt2.xyz, vt2.xyz, va6.xyz",
                "sub vt1.xyz, vt1.xyz, vt0.xyz",
                "mul vt1.xyz, vt1.xyz, vc6.xxx",
                "add vt0.xyz, vt0.xyz, vt1.xyz",
                "mul vt2.w, va1.x, vc6.z",
                "add vt2.w, vt2.w, vc6.y",
                "sub vt2.xyz, vt2.xyz, vt0.xyz",
                "mul vt2.xyz, vt2.xyz, vt2.www",
                "add vt0.xyz, vt0.xyz, vt2.xyz",
                "mul vt0.xyz, vt0.xyz, vc8.yyy",
                "sub vt0.xyz, vt0.xyz, vc8.zzz"
            ];
            if (high) ops.push(
                // Compute Cartesian normals for all three poses in parallel.
                // Blending azimuths directly would flash at the angle wrap.
                "mov vt3.x, va2.w",
                "mov vt3.y, va4.w",
                "mov vt3.z, va6.w",
                "mov vt4.x, va3.w",
                "mov vt4.y, va5.w",
                "mov vt4.z, va7.w",
                "sub vt3.xyz, vt3.xyz, vc8.www",
                "sub vt4.xyz, vt4.xyz, vc8.www",
                "mul vt3.xyz, vt3.xyz, vc9.xxx",
                "mul vt4.xyz, vt4.xyz, vc9.yyy",
                "sin vt5.xyz, vt3.xyz",
                "cos vt6.xyz, vt3.xyz",
                "cos vt7.xyz, vt4.xyz",
                "sin vt4.xyz, vt4.xyz",
                "mul vt5.xyz, vt5.xyz, vt7.xyz",
                "mul vt6.xyz, vt6.xyz, vt7.xyz",
                "sub vt1.x, vc9.w, vc6.x",
                "mov vt1.y, vc6.x",
                "sub vt1.w, vc9.w, vt2.w",
                "mul vt1.xy, vt1.xy, vt1.ww",
                "mov vt1.z, vt2.w",
                "dp3 vt3.x, vt5.xyz, vt1.xyz",
                "dp3 vt3.y, vt4.xyz, vt1.xyz",
                "dp3 vt3.z, vt6.xyz, vt1.xyz",
                "nrm vt3.xyz, vt3.xyz"
            );
            ops.push(
                // Turn the lower body into the actual travel direction.
                "mul vt1.xy, vc7.xy, va1.yy",
                "mul vt2.xy, vt0.xz, vt1.xx",
                "mul vt4.xy, vt0.zx, vt1.yy",
                "add vt2.x, vt2.x, vt4.x",
                "sub vt2.y, vt2.y, vt4.y",
                "add vt0.x, vt0.x, vt2.x",
                "add vt0.z, vt0.z, vt2.y"
            );
            if (high) ops.push(
                "mul vt2.xy, vt3.xz, vt1.xx",
                "mul vt4.xy, vt3.zx, vt1.yy",
                "add vt2.x, vt2.x, vt4.x",
                "sub vt2.y, vt2.y, vt4.y",
                "add vt3.x, vt3.x, vt2.x",
                "add vt3.z, vt3.z, vt2.y"
            );
            return finish(ops,high,false);
        }

        // All of the rigid kit can share the body lighting and aim. A static
        // surface is transformed with two wrist samples and a third blend
        // already combined on the CPU. va0 = colour, va1 = normal/metal,
        // va2 = position, va3 = local part masks.
        public static function mounted():String {
            var ops:Array=[
                "mov vt1, va2",
                "mov vt1.w, vc9.w",
                "mul vt2.xyz, va3.xxx, vc19.xyz",
                "add vt1.xyz, vt1.xyz, vt2.xyz",
                "mul vt2.x, va3.y, vc20.w",
                "sub vt1.x, vt1.x, vt2.x",
                // Collapse the two cones and five sparks into the muzzle
                // unless the current action is the firing gesture.
                "sub vt2.xyz, vc20.xyz, va2.xyz",
                "sub vt2.w, vc9.w, vc19.w",
                "mul vt2.w, vt2.w, va3.z",
                "mul vt2.xyz, vt2.xyz, vt2.www",
                "add vt1.xyz, vt1.xyz, vt2.xyz",
                "m34 vt0.xyz, vt1, vc16",
                "add vt1.xyz, va1.xyz, va1.xyz",
                "sub vt1.xyz, vt1.xyz, vc9.www",
                "m33 vt3.xyz, vt1, vc16",
                "nrm vt3.xyz, vt3.xyz"
            ];
            return finish(ops,true,true);
        }

        private static function finish(ops:Array,high:Boolean,gun:Boolean):String {
            var upper:String=gun ? "vc9.ww" : "va1.xx";
            ops.push(
                // Rotate hands and the mounted weapon around the lower ribs.
                "mul vt1.xy, vc15.xy, "+upper,
                "sub vt4.x, vt0.y, vc15.z",
                "mov vt4.y, vt0.z",
                "mul vt2.xy, vt4.xy, vt1.xx",
                "mul vt4.xy, vt4.yx, vt1.yy",
                "sub vt2.x, vt2.x, vt4.x",
                "add vt2.y, vt2.y, vt4.y",
                "add vt0.y, vt0.y, vt2.x",
                "add vt0.z, vt0.z, vt2.y"
            );
            if (high) ops.push(
                "mul vt2.xy, vt3.yz, vt1.xx",
                "mul vt4.xy, vt3.zy, vt1.yy",
                "sub vt2.x, vt2.x, vt4.x",
                "add vt2.y, vt2.y, vt4.y",
                "add vt3.y, vt3.y, vt2.x",
                "add vt3.z, vt3.z, vt2.y"
            );
            ops.push(
                // Brief, asymmetric shoulder flinch. No root displacement.
                "mul vt1.xy, vc7.zw, "+upper,
                "add vt0.xy, vt0.xy, vt1.xy",
                "mul vt1.xy, vt0.xz, vc4.xx",
                "mul vt2.xy, vt0.zx, vc4.yy",
                "add vt0.x, vt1.x, vt2.x",
                "sub vt0.z, vt1.y, vt2.y",
                "mov vt0.w, vc9.w",
                "add vt0.xyz, vt0.xyz, vc5.xyz",
                "m44 op, vt0, vc0"
            );
            if (high) ops.push(
                // World-space sun and edge light, independently tinted cloth.
                "mul vt1.xy, vt3.xz, vc4.xx",
                "mul vt2.xy, vt3.zx, vc4.yy",
                "add vt3.x, vt1.x, vt2.x",
                "sub vt3.z, vt1.y, vt2.y",
                "dp3 vt1.x, vt3.xyz, vc10.xyz",
                "sat vt1.x, vt1.x",
                "mul vt1.x, vt1.x, vc10.w",
                "mul vt1.y, vt3.y, vc11.x",
                "add vt1.y, vt1.y, vc11.y",
                "add vt1.x, vt1.x, vt1.y"
            );
            else ops.push(
                // Low-detail mode uses hemispheric lighting. The vertical
                // angle is continuous across frames and invariant under yaw.
                "sub vt1.x, va5.w, va3.w",
                "mul vt1.x, vt1.x, vc6.x",
                "add vt1.x, vt1.x, va3.w",
                "sub vt1.y, va7.w, vt1.x",
                "mul vt1.y, vt1.y, vt2.w",
                "add vt1.x, vt1.x, vt1.y",
                "mul vt1.x, vt1.x, vc4.z",
                "add vt1.x, vt1.x, vc4.w"
            );
            ops.push(
                "mul vt1.y, va0.w, vc11.z",
                "add vt1.x, vt1.x, vt1.y",
                "mul vt2.xyz, "+(gun?"vc14.www":"va1.zzz")+", vc12.xyz",
                "add vt2.xyz, vt2.xyz, vc9.www",
                "mul vt2.xyz, vt2.xyz, va0.xyz",
                "mul vt2.xyz, vt2.xyz, vt1.xxx"
            );
            if (high) ops.push(
                "dp3 vt1.y, vt3.xyz, vc3.xyz",
                "abs vt1.y, vt1.y",
                "sub vt1.y, vc9.w, vt1.y",
                "mul vt1.y, vt1.y, vt1.y"
            );
            else ops.push("mov vt1.y, vc5.w");
            ops.push(
                "mul vt1.z, va1.w, vc11.w",
                "mul vt1.z, vt1.z, vt1.y",
                "add vt2.xyz, vt2.xyz, vt1.zzz",
                "mul vt3.xyz, vc13.xyz, vt1.yyy",
                "add vt2.xyz, vt2.xyz, vt3.xyz",
                "mul vt3.xyz, vc14.xyz, vc6.www",
                "add vt2.xyz, vt2.xyz, vt3.xyz",
                "mov vt2.w, vc9.w",
                "mov v0, vt2"
            );
            return ops.join("\n");
        }
    }
}
