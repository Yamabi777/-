Shader "Otradnaya/Foliage"
{
    Properties
    {
        _Color ("Color", Color) = (1,1,1,1)
        _MainTex ("Albedo", 2D) = "white" {}
        _Cutoff ("Cutoff", Range(0,1)) = 0.3
        _Glossiness ("Smoothness", Range(0,1)) = 0.1
        [HDR] _EmissionColor ("Emission Color", Color) = (0,0,0,1)
        _EmissionBoost ("Emission Boost", Float) = 0
        _VertexColor ("Use Vertex Color", Float) = 0
        [Enum(UnityEngine.Rendering.CullMode)] _Cull ("Cull Mode", Float) = 0
    }
    SubShader
    {
        Tags { "Queue"="AlphaTest" "RenderType"="TransparentCutout" "IgnoreProjector"="True" }
        LOD 200
        Cull [_Cull]
        CGPROGRAM
        #pragma surface surf Standard alphatest:_Cutoff addshadow fullforwardshadows
        #pragma target 3.0
        sampler2D _MainTex;
        fixed4 _Color;
        half _Glossiness;
        fixed4 _EmissionColor;
        half _EmissionBoost;
        half _VertexColor;
        struct Input
        {
            float2 uv_MainTex;
            float4 color : COLOR;
        };
        void surf (Input IN, inout SurfaceOutputStandard o)
        {
            fixed4 c = tex2D(_MainTex, IN.uv_MainTex) * _Color;
            if (_VertexColor > 0.5)
            {
                c.rgb *= IN.color.rgb;
            }
            o.Albedo = c.rgb;
            o.Metallic = 0.0;
            o.Smoothness = _Glossiness;
            o.Occlusion = 1.0;
            o.Emission = _EmissionColor.rgb * _EmissionBoost * 0.2;
            o.Alpha = c.a * _Color.a;
        }
        ENDCG
    }
    FallBack "Transparent/Cutout/Diffuse"
}
