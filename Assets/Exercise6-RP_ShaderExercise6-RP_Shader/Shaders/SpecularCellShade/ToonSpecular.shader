Shader "Custom/ToonSpecularURP"
{
    Properties
    {
        _MainColor ("Main Color", Color) = (1, 1, 1, 1)
        _AmbientLight ("Ambient Light", Color) = (0.05, 0.08, 0.2, 1)
        _Gloss ("Gloss", Range(1, 256)) = 32
        _GlossStepFalloff ("Gloss Step Falloff", Range(0, 1)) = 0.5
        _LightStepFalloff ("Light Step Falloff", Range(0, 1)) = 0.3
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque"
            "RenderPipeline" = "UniversalPipeline"
            "Queue" = "Geometry"
        }

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            // Needed for the SRP Batcher
            CBUFFER_START(UnityPerMaterial)
                float4 _MainColor;
                float4 _AmbientLight;
                float  _Gloss;
                float  _GlossStepFalloff;
                float  _LightStepFalloff;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
            };

            Varyings vert (Attributes IN)
            {
                Varyings OUT;
                OUT.positionCS = TransformObjectToHClip(IN.positionOS.xyz);
                OUT.positionWS = TransformObjectToWorld(IN.positionOS.xyz);
                OUT.normalWS   = TransformObjectToWorldNormal(IN.normalOS);
                return OUT;
            }

            half4 frag (Varyings IN) : SV_Target
            {
                Light mainLight = GetMainLight();

                float3 N = normalize(IN.normalWS);
                float3 L = normalize(mainLight.direction);   // points toward the light
                float3 V = normalize(_WorldSpaceCameraPos - IN.positionWS);

                // Diffuse (bottom branch of the graph)
                float  NdotL   = max(0, dot(N, L));
                float3 diffuse = step(_LightStepFalloff, NdotL) * mainLight.color;

                // Specular (top branch of the graph)
                float3 R        = reflect(-V, N);
                float  specRaw  = pow(max(0, dot(R, L)), _Gloss);
                float3 specular = step(_GlossStepFalloff, specRaw) * mainLight.color;

                // (diffuse + ambient) * mainColor + specular
                float3 col = (diffuse + _AmbientLight.rgb) * _MainColor.rgb + specular;
                return half4(col, 1);
            }
            ENDHLSL
        }

        // Lets the object cast shadows
        UsePass "Universal Render Pipeline/Lit/ShadowCaster"
    }
}