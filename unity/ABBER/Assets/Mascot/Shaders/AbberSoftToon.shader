// Soft "premium toy" look for the Abber mascot (built-in render pipeline):
// wrapped diffuse with tinted shadows, soft specular, and a fresnel rim glow.
Shader "Abber/SoftToon"
{
    Properties
    {
        _Color ("Color", Color) = (1,1,1,1)
        _Gloss ("Gloss", Range(0,1)) = 0.4
        _Wrap ("Wrap", Range(0,1)) = 0.5
        _ShadowTint ("Shadow Tint", Color) = (0.55,0.5,0.8,1)
        _RimColor ("Rim Color", Color) = (0.78,0.68,1,1)
        _RimPower ("Rim Power", Range(0.5,8)) = 3
        _RimStrength ("Rim Strength", Range(0,2)) = 0.5
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        LOD 200

        CGPROGRAM
        #pragma surface surf SoftToon fullforwardshadows
        #pragma target 3.0

        fixed4 _Color, _ShadowTint, _RimColor;
        half _Gloss, _Wrap, _RimPower, _RimStrength;

        struct Input
        {
            float3 viewDir;
            float3 worldNormal;
        };

        struct SurfaceOutputToon
        {
            fixed3 Albedo;
            fixed3 Normal;
            fixed3 Emission;
            half Specular;
            fixed Gloss;
            fixed Alpha;
        };

        half4 LightingSoftToon (SurfaceOutputToon s, half3 lightDir, half3 viewDir, half atten)
        {
            half ndl = dot(s.Normal, lightDir);
            half w = saturate((ndl + _Wrap) / (1.0 + _Wrap));
            w = smoothstep(0.0, 1.0, w);
            half lightAmt = w * atten;
            half3 diffuse = s.Albedo * _LightColor0.rgb * lightAmt;
            half3 shade = s.Albedo * _ShadowTint.rgb * _LightColor0.rgb * (1.0 - lightAmt) * 0.22;
            half3 h = normalize(lightDir + viewDir);
            half spec = pow(saturate(dot(s.Normal, h)), lerp(10.0, 160.0, s.Gloss)) * s.Gloss * 0.55 * atten;
            return half4(diffuse + shade + _LightColor0.rgb * spec, s.Alpha);
        }

        void surf (Input IN, inout SurfaceOutputToon o)
        {
            o.Albedo = _Color.rgb;
            o.Gloss = _Gloss;
            o.Specular = _Gloss;
            half rim = 1.0 - saturate(dot(normalize(IN.viewDir), normalize(IN.worldNormal)));
            o.Emission = _RimColor.rgb * pow(rim, _RimPower) * _RimStrength;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
