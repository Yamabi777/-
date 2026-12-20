Shader "Otradnaya/Water"
{
    Properties
    {
        _Color ("Color", Color) = (0.05, 0.30, 0.42, 0.82)
        _Glossiness ("Smoothness", Range(0,1)) = 0.92
        _WaveScale ("Wave Scale", Float) = 1.0
        _WaveSpeed ("Wave Speed", Float) = 0.6
    }
    SubShader
    {
        Tags { "Queue"="Transparent" "RenderType"="Transparent" "IgnoreProjector"="True" }
        LOD 200
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard alpha:fade
        #pragma target 3.0
        fixed4 _Color;
        half _Glossiness;
        half _WaveScale;
        half _WaveSpeed;
        struct Input
        {
            float3 worldPos;
            float4 color : COLOR;
        };
        void surf (Input IN, inout SurfaceOutputStandard o)
        {
            float2 p = IN.worldPos.xz * _WaveScale;
            float t = _Time.y * _WaveSpeed;
            float w1 = sin(p.x * 0.21 + p.y * 0.13 + t * 1.3) * 0.5 + 0.5;
            float w2 = sin(p.x * -0.11 + p.y * 0.27 - t * 1.7) * 0.5 + 0.5;
            float w = w1 * 0.55 + w2 * 0.45;
            fixed4 c = _Color;
            o.Albedo = c.rgb * (0.82 + 0.30 * w);
            o.Smoothness = _Glossiness;
            o.Metallic = 0.0;
            o.Occlusion = 1.0;
            o.Emission = c.rgb * (0.10 + 0.10 * w);
            o.Alpha = c.a;
        }
        ENDCG
    }
    FallBack "Transparent/Diffuse"
}
