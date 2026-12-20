Shader "Otradnaya/Sky"
{
    Properties
    {
        _Top ("Top", Color) = (0.16, 0.38, 0.78, 1)
        _Horizon ("Horizon", Color) = (0.72, 0.83, 0.93, 1)
        _Bottom ("Bottom", Color) = (0.20, 0.24, 0.18, 1)
        _SunDir ("Sun Direction", Vector) = (0.3, 0.8, 0.2, 0)
        _SunColor ("Sun Color", Color) = (1, 0.9, 0.7, 1)
        _SunGlow ("Sun Glow", Float) = 1
    }
    SubShader
    {
        Tags { "Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox" }
        Cull Off
        ZWrite Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            fixed4 _Top;
            fixed4 _Horizon;
            fixed4 _Bottom;
            float4 _SunDir;
            fixed4 _SunColor;
            half _SunGlow;
            struct appdata
            {
                float4 vertex : POSITION;
            };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 dir : TEXCOORD0;
            };
            v2f vert (appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.dir = v.vertex.xyz;
                return o;
            }
            fixed4 frag (v2f i) : SV_Target
            {
                float3 d = normalize(i.dir);
                float h = d.y;
                fixed3 col;
                if (h >= 0.0)
                {
                    col = lerp(_Horizon.rgb, _Top.rgb, pow(saturate(h), 0.55));
                }
                else
                {
                    col = lerp(_Horizon.rgb, _Bottom.rgb, saturate(-h * 3.0));
                }
                float sd = saturate(dot(d, normalize(_SunDir.xyz)));
                col += _SunColor.rgb * (pow(sd, 600.0) * 2.0 + pow(sd, 16.0) * 0.18) * _SunGlow;
                return fixed4(col, 1.0);
            }
            ENDCG
        }
    }
}
