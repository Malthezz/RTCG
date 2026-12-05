
Shader "Custom/ToneDissolve"
{
    Properties
    {
        _MainColor ("Main Color", Color) = (0,0,0,1)
        _EdgeColor ("Edge Color", Color) = (0,0.5,1,1)

        _NoiseScale ("Noise Scale", Float) = 5
        _Progress ("Progress", Range(0,1)) = 0

        _EdgeWidth ("Edge Percent", Range(0,0.5)) = 0.05
    }

    SubShader
    {
        Tags
        {
            "RenderPipeline" = "UniversalPipeline"
            "RenderType" = "TransparentCutout"
            "Queue" = "AlphaTest"
        }

        Pass
        {
            Name "Dissolve"

            Tags { "LightMode" = "UniversalForward" }

            Cull Back
            ZWrite On

            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _MainColor;
                float4 _EdgeColor;
                float _NoiseScale;
                float _Progress;
                float _EdgeWidth;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionHCS : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            // Vertex shader
            Varyings vert(Attributes input)
            {
                Varyings output;

                output.positionHCS =
                    TransformObjectToHClip(input.positionOS.xyz);

                output.uv = input.uv;

                return output;
            }

            // Procedural noise
            float Hash(float2 p)
            {
                return frac(
                    sin(dot(p, float2(127.1, 311.7)))
                    * 43758.5453
                );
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

                return lerp(
                    lerp(a, b, f.x),
                    lerp(c, d, f.x),
                    f.y
                );
            }

            // Fragment shader
            half4 frag(Varyings input) : SV_Target
            {
                // Generate noise using UV coordinates
                float noise = Noise(input.uv * _NoiseScale);

                // Remap progress is already normalized to 0-1
                float threshold = _Progress;

                // Remove pixels below the threshold
                clip(noise - threshold);

                // Calculate the edge mask
                float edge = 1.0 - smoothstep(
                    threshold,
                    threshold + _EdgeWidth,
                    noise
                );

                // Blend main color and edge color
                float3 finalColor = lerp(
                    _MainColor.rgb,
                    _EdgeColor.rgb,
                    edge
                );

                return half4(finalColor, 1);
            }

            ENDHLSL
        }
    }
}
