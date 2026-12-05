Shader "Custom/CellShadeDissolve"
{
    Properties
    {
        [Header(Toon Lighting)]
        _MainColor ("Main Color", Color) = (1, 1, 1, 1)
        _AmbientLight ("Ambient Light", Color) = (0.05, 0.08, 0.2, 1)
        _Gloss ("Gloss", Range(1, 256)) = 32
        _GlossStepFalloff ("Gloss Step Falloff", Range(0, 1)) = 0.5
        _LightStepFalloff ("Light Step Falloff", Range(0, 1)) = 0.3

        [Header(Dissolve)]
        [HDR] _EdgeColor ("Edge Color", Color) = (0, 0.5, 1, 1)
        _NoiseScale ("Noise Scale", Float) = 5
        _Progress ("Progress", Range(0, 1)) = 0
        _EdgeWidth ("Edge Percent", Range(0, 0.5)) = 0.05
    }

    SubShader
    {
        Tags
        {
            "RenderPipeline" = "UniversalPipeline"
            "RenderType" = "TransparentCutout"
            "Queue" = "AlphaTest"
        }

        // Shared by every pass: includes, material properties, noise
        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

        CBUFFER_START(UnityPerMaterial)
            float4 _MainColor;
            float4 _AmbientLight;
            float  _Gloss;
            float  _GlossStepFalloff;
            float  _LightStepFalloff;

            float4 _EdgeColor;
            float  _NoiseScale;
            float  _Progress;
            float  _EdgeWidth;
        CBUFFER_END

        float Hash(float2 p)
        {
            return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
        }

        float Noise(float2 p)
        {
            float2 i = floor(p);
            float2 f = frac(p);
            f = f * f * (3.0 - 2.0 * f);

            float a = Hash(i);
            float b = Hash(i + float2(1, 0));
            float c = Hash(i + float2(0, 1));
            float d = Hash(i + float2(1, 1));

            return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
        }
        ENDHLSL

        // ---------------------------------------------------------
        // Main pass: toon lighting + dissolve
        // ---------------------------------------------------------
        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }

            Cull Back
            ZWrite On

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                float2 uv         : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
                float2 uv         : TEXCOORD2;
            };

            Varyings vert (Attributes IN)
            {
                Varyings OUT;
                OUT.positionCS = TransformObjectToHClip(IN.positionOS.xyz);
                OUT.positionWS = TransformObjectToWorld(IN.positionOS.xyz);
                OUT.normalWS   = TransformObjectToWorldNormal(IN.normalOS);
                OUT.uv         = IN.uv;
                return OUT;
            }

            half4 frag (Varyings IN) : SV_Target
            {
                // ----- Dissolve: discard first so we skip the lighting work -----
                float noise = Noise(IN.uv * _NoiseScale);
                clip(noise - _Progress);

                float edge = 1.0 - smoothstep(_Progress, _Progress + _EdgeWidth, noise);

                // ----- Toon lighting -----
                Light mainLight = GetMainLight();

                float3 N = normalize(IN.normalWS);
                float3 L = normalize(mainLight.direction);
                float3 V = normalize(_WorldSpaceCameraPos - IN.positionWS);

                float  NdotL   = max(0, dot(N, L));
                float3 diffuse = step(_LightStepFalloff, NdotL) * mainLight.color;

                float3 R        = reflect(-V, N);
                float  specRaw  = pow(max(0, dot(R, L)), _Gloss);
                float3 specular = step(_GlossStepFalloff, specRaw) * mainLight.color;

                float3 lit = (diffuse + _AmbientLight.rgb) * _MainColor.rgb + specular;

                // ----- Blend the dissolve edge over the lit color -----
                float3 finalColor = lerp(lit, _EdgeColor.rgb, edge);

                return half4(finalColor, 1);
            }
            ENDHLSL
        }

        // ---------------------------------------------------------
        // Shadow pass: same clip, so the shadow dissolves too
        // ---------------------------------------------------------
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }

            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma vertex ShadowVert
            #pragma fragment ShadowFrag
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW

            float3 _LightDirection;
            float3 _LightPosition;

            struct ShadowAttributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                float2 uv         : TEXCOORD0;
            };

            struct ShadowVaryings
            {
                float4 positionCS : SV_POSITION;
                float2 uv         : TEXCOORD0;
            };

            ShadowVaryings ShadowVert (ShadowAttributes IN)
            {
                ShadowVaryings OUT;

                float3 positionWS = TransformObjectToWorld(IN.positionOS.xyz);
                float3 normalWS   = TransformObjectToWorldNormal(IN.normalOS);

            #if _CASTING_PUNCTUAL_LIGHT_SHADOW
                float3 lightDir = normalize(_LightPosition - positionWS);
            #else
                float3 lightDir = _LightDirection;
            #endif

                float4 positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, lightDir));

            #if UNITY_REVERSED_Z
                positionCS.z = min(positionCS.z, UNITY_NEAR_CLIP_VALUE);
            #else
                positionCS.z = max(positionCS.z, UNITY_NEAR_CLIP_VALUE);
            #endif

                OUT.positionCS = positionCS;
                OUT.uv = IN.uv;
                return OUT;
            }

            half4 ShadowFrag (ShadowVaryings IN) : SV_Target
            {
                clip(Noise(IN.uv * _NoiseScale) - _Progress);
                return 0;
            }
            ENDHLSL
        }
    }
}