Shader "Otradnaya/Lit"
{
    Properties
    {
        _Color ("Color", Color) = (1,1,1,1)
        _MainTex ("Albedo", 2D) = "white" {}
        _Glossiness ("Smoothness", Range(0,1)) = 0.25
        _Metallic ("Metallic", Range(0,1)) = 0.0
        [HDR] _EmissionColor ("Emission Color", Color) = (0,0,0,1)
        _EmissionBoost ("Emission Boost", Float) = 0
        _Triplanar ("Use Triplanar", Float) = 0
        _Scale ("Triplanar Scale", Float) = 0.3
        _VertexColor ("Use Vertex Color", Float) = 0
        [Enum(UnityEngine.Rendering.CullMode)] _Cull ("Cull Mode", Float) = 2
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        LOD 200
        Cull [_Cull]
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows addshadow
        #pragma target 3.0
        sampler2D _MainTex;
        fixed4 _Color;
        half _Glossiness;
        half _Metallic;
        fixed4 _EmissionColor;
        half _EmissionBoost;
        half _Triplanar;
        half _Scale;
        half _VertexColor;
        struct Input
        {
            float2 uv_MainTex;
            float3 worldPos;
            float4 color : COLOR;
            float3 worldNormal;
            INTERNAL_DATA
        };
        void surf (Input IN, inout SurfaceOutputStandard o)
        {
            fixed4 c = _Color;
            if (_VertexColor > 0.5)
            {
                c.rgb *= IN.color.rgb;
            }
            fixed4 tex;
            if (_Triplanar > 0.5)
            {
                float3 wn = WorldNormalVector(IN, o.Normal);
                float3 bw = pow(abs(wn), 4.0);
                bw /= max(1e-4, bw.x + bw.y + bw.z);
                float3 p = IN.worldPos * _Scale;
                fixed4 cx = tex2D(_MainTex, p.zy);
                fixed4 cy = tex2D(_MainTex, p.xz);
                fixed4 cz = tex2D(_MainTex, p.xy);
                tex = cx * bw.x + cy * bw.y + cz * bw.z;
            }
            else
            {
                tex = tex2D(_MainTex, IN.uv_MainTex);
            }
            fixed4 col = tex * c;
            o.Albedo = col.rgb;
            o.Metallic = _Metallic;
            o.Smoothness = _Glossiness;
            o.Occlusion = 1.0;
            o.Emission = _EmissionColor.rgb * _EmissionBoost * max(col.rgb, fixed3(0.15, 0.15, 0.15));
            o.Alpha = 1.0;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
