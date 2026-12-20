using UnityEngine;

namespace Otradnaya
{
    /// <summary>Сборка процедурных моделей машин из примитивов (седан Rio, Гранта, SUV, классика, хэтчбек, фургон).</summary>
    public static class CarModelBuilder
    {
        public class CarParts
        {
            public Transform model;
            public Transform[] wheels = new Transform[4]; // FL, FR, RL, RR (pivots)
            public Material headMat;
            public Material tailMat;
            public Material paintMat;
            public float length = 4.2f;
            public float width = 1.68f;
            public float wheelRadius = 0.305f;
            public float wheelBase = 2.6f;
            public float height = 1.45f;
        }

        public static readonly Color[] Colors =
        {
            new Color(0.80f, 0.82f, 0.84f), // серебристый
            new Color(0.06f, 0.065f, 0.075f), // чёрный
            new Color(0.55f, 0.58f, 0.62f), // серый металлик
            new Color(0.24f, 0.26f, 0.30f), // тёмно-серый
            new Color(0.10f, 0.22f, 0.42f), // синий
            new Color(0.48f, 0.09f, 0.09f), // красный
            new Color(0.12f, 0.30f, 0.18f), // зелёный
            new Color(0.62f, 0.55f, 0.40f), // бежевый
        };

        private static Material NewMat(Color c, float smooth, float metallic, Color? emission = null)
        {
            var m = new Material(MatLib.LitShader);
            m.SetColor("_Color", c);
            m.SetFloat("_Glossiness", smooth);
            m.SetFloat("_Metallic", metallic);
            m.SetFloat("_Triplanar", 0f);
            m.SetFloat("_VertexColor", 0f);
            m.SetInt("_Cull", 2);
            if (emission.HasValue)
            {
                m.SetColor("_EmissionColor", emission.Value);
                m.SetFloat("_EmissionBoost", 0f);
            }
            else
            {
                m.SetFloat("_EmissionBoost", 0f);
            }
            return m;
        }

        private static GameObject Part(Transform parent, PrimitiveType type, Vector3 pos, Vector3 scale, Vector3 euler, Material mat)
        {
            var go = GameObject.CreatePrimitive(type);
            Object.Destroy(go.GetComponent<Collider>());
            go.transform.SetParent(parent, false);
            go.transform.localPosition = pos;
            go.transform.localEulerAngles = euler;
            go.transform.localScale = scale;
            var r = go.GetComponent<MeshRenderer>();
            r.sharedMaterial = mat;
            r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.On;
            r.receiveShadows = true;
            return go;
        }

        public static CarParts Build(Transform parent, string modelName, Color bodyColor)
        {
            var parts = new CarParts();
            string mn = modelName != null ? modelName.ToLowerInvariant() : "granta";
            float L = 4.21f, W = 1.68f, wheelR = 0.305f, wb = 2.55f, bodyBottom = 0.34f, bodyH = 0.58f, cabinH = 0.46f, cabinLen = 1.90f, cabinZ = -0.20f;
            bool sedan = true;
            bool highRoof = false;
            switch (mn)
            {
                case "rio":
                    L = 4.37f; W = 1.72f; wheelR = 0.310f; wb = 2.60f; bodyH = 0.60f; cabinH = 0.46f; cabinLen = 1.95f; cabinZ = -0.18f; sedan = true; break;
                case "suv":
                    L = 4.12f; W = 1.72f; wheelR = 0.335f; wb = 2.55f; bodyBottom = 0.40f; bodyH = 0.66f; cabinH = 0.52f; cabinLen = 2.15f; cabinZ = -0.30f; sedan = false; highRoof = true; break;
                case "classic":
                    L = 4.05f; W = 1.64f; wheelR = 0.300f; wb = 2.42f; bodyH = 0.56f; cabinH = 0.44f; cabinLen = 1.75f; cabinZ = -0.10f; sedan = true; break;
                case "hatch":
                    L = 3.95f; W = 1.66f; wheelR = 0.300f; wb = 2.50f; bodyH = 0.58f; cabinH = 0.46f; cabinLen = 2.00f; cabinZ = -0.36f; sedan = false; break;
                case "van":
                    L = 4.50f; W = 1.80f; wheelR = 0.320f; wb = 2.80f; bodyBottom = 0.38f; bodyH = 0.86f; cabinH = 0.58f; cabinLen = 2.75f; cabinZ = -0.55f; sedan = false; highRoof = true; break;
                default: // sedan / granta
                    L = 4.21f; W = 1.68f; wheelR = 0.305f; wb = 2.55f; bodyH = 0.58f; cabinH = 0.46f; cabinLen = 1.90f; cabinZ = -0.20f; sedan = true; break;
            }
            parts.length = L; parts.width = W; parts.wheelRadius = wheelR; parts.wheelBase = wb;
            float bodyY = bodyBottom + bodyH * 0.5f;
            float topY = bodyBottom + bodyH;              // верх кузова
            float cabinY = topY + cabinH * 0.5f;          // центр кабины
            float roofY = topY + cabinH + 0.015f;

            Material paint = NewMat(bodyColor, 0.78f, 0.35f);
            Material glass = NewMat(new Color(0.05f, 0.07f, 0.09f), 0.88f, 0.25f);
            Material blackTrim = NewMat(new Color(0.055f, 0.055f, 0.06f), 0.25f, 0.0f);
            Material chrome = NewMat(new Color(0.66f, 0.68f, 0.70f), 0.82f, 0.75f);
            Material tire = NewMat(new Color(0.045f, 0.045f, 0.05f), 0.12f, 0.0f);
            Material hub = NewMat(new Color(0.60f, 0.62f, 0.64f), 0.72f, 0.65f);
            Material head = NewMat(new Color(0.86f, 0.86f, 0.80f), 0.85f, 0.1f, new Color(1f, 0.9f, 0.68f));
            Material tail = NewMat(new Color(0.45f, 0.04f, 0.04f), 0.8f, 0.1f, new Color(1f, 0.1f, 0.06f));
            Material plateMat = NewMat(new Color(0.9f, 0.9f, 0.88f), 0.3f, 0.0f);
            parts.paintMat = paint; parts.headMat = head; parts.tailMat = tail;

            var model = new GameObject("Model").transform;
            model.SetParent(parent, false);
            parts.model = model;

            // кузов
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyY, 0f), new Vector3(W, bodyH, L), Vector3.zero, paint);
            // расширение порогов/низ
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyBottom + 0.06f, 0f), new Vector3(W * 1.01f, 0.16f, L * 0.92f), Vector3.zero, blackTrim);
            // капот и крышка багажника чуть уже
            float frontOverhang = L * 0.5f - wb * 0.5f; // выступающая часть
            bool hatchRear = !sedan;
            if (!hatchRear)
            {
                Part(model, PrimitiveType.Cube, new Vector3(0f, topY + 0.015f, L * 0.5f - frontOverhang * 0.95f), new Vector3(W * 0.94f, 0.05f, frontOverhang * 1.5f), Vector3.zero, paint);
                Part(model, PrimitiveType.Cube, new Vector3(0f, topY + 0.03f, -L * 0.5f + frontOverhang * 1.05f), new Vector3(W * 0.92f, 0.06f, frontOverhang * 1.15f), Vector3.zero, paint);
            }
            // кабина (стеклянный блок) + крыша
            Part(model, PrimitiveType.Cube, new Vector3(0f, cabinY, cabinZ), new Vector3(W * 0.86f, cabinH, cabinLen), Vector3.zero, glass);
            Part(model, PrimitiveType.Cube, new Vector3(0f, roofY, cabinZ - (sedan ? 0.06f : 0.02f)), new Vector3(W * 0.82f, 0.07f, cabinLen * 0.88f), Vector3.zero, paint);
            // стойки A (перед) и C (зад)
            float cabinFront = cabinZ + cabinLen * 0.5f;
            float cabinRear = cabinZ - cabinLen * 0.5f;
            float pillarH = cabinH + 0.02f;
            foreach (float sx in new[] { -1f, 1f })
            {
                Part(model, PrimitiveType.Cube, new Vector3(sx * W * 0.415f, cabinY, cabinFront), new Vector3(0.07f, pillarH, 0.11f), new Vector3(-20f, 0f, 0f), paint);
                Part(model, PrimitiveType.Cube, new Vector3(sx * W * 0.415f, cabinY, cabinZ), new Vector3(0.07f, pillarH, 0.10f), Vector3.zero, paint);
                Part(model, PrimitiveType.Cube, new Vector3(sx * W * 0.415f, cabinY, cabinRear), new Vector3(0.07f, pillarH, 0.11f), new Vector3(sedan ? 24f : 10f, 0f, 0f), paint);
                // зеркала
                Part(model, PrimitiveType.Cube, new Vector3(sx * (W * 0.5f + 0.07f), topY + 0.14f, cabinFront - 0.18f), new Vector3(0.16f, 0.10f, 0.08f), Vector3.zero, paint);
            }
            // бамперы
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyBottom + 0.18f, L * 0.5f - 0.03f), new Vector3(W * 1.02f, 0.24f, 0.14f), Vector3.zero, bodyColor.grayscale > 0.5f ? blackTrim : paint);
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyBottom + 0.18f, -L * 0.5f + 0.03f), new Vector3(W * 1.02f, 0.24f, 0.14f), Vector3.zero, bodyColor.grayscale > 0.5f ? blackTrim : paint);
            // решётка и фары
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyY + 0.04f, L * 0.5f - 0.01f), new Vector3(W * 0.42f, 0.15f, 0.05f), Vector3.zero, blackTrim);
            foreach (float sx in new[] { -1f, 1f })
            {
                Part(model, PrimitiveType.Cube, new Vector3(sx * W * 0.31f, bodyY + 0.09f, L * 0.5f - 0.005f), new Vector3(0.36f, 0.14f, 0.06f), Vector3.zero, head);
                Part(model, PrimitiveType.Cube, new Vector3(sx * W * 0.32f, bodyY + 0.11f, -L * 0.5f + 0.005f), new Vector3(0.32f, 0.13f, 0.06f), Vector3.zero, tail);
                Part(model, PrimitiveType.Cube, new Vector3(sx * W * 0.27f, bodyBottom + 0.20f, L * 0.5f - 0.005f), new Vector3(0.14f, 0.07f, 0.04f), Vector3.zero, head);
            }
            // номерные знаки
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyBottom + 0.17f, L * 0.5f + 0.045f), new Vector3(0.48f, 0.11f, 0.02f), Vector3.zero, plateMat);
            Part(model, PrimitiveType.Cube, new Vector3(0f, bodyY + 0.03f, -L * 0.5f - 0.045f), new Vector3(0.48f, 0.11f, 0.02f), Vector3.zero, plateMat);
            // антенна
            Part(model, PrimitiveType.Cylinder, new Vector3(0f, roofY + 0.26f, cabinZ - cabinLen * 0.32f), new Vector3(0.018f, 0.26f, 0.018f), Vector3.zero, blackTrim);

            // колёса
            float halfTrack = W * 0.5f - 0.05f;
            float axleZ = wb * 0.5f;
            Vector3[] wpos =
            {
                new Vector3(halfTrack, wheelR, axleZ),
                new Vector3(-halfTrack, wheelR, axleZ),
                new Vector3(halfTrack, wheelR, -axleZ),
                new Vector3(-halfTrack, wheelR, -axleZ),
            };
            for (int i = 0; i < 4; i++)
            {
                var pivot = new GameObject("Wheel_" + i).transform;
                pivot.SetParent(model, false);
                pivot.localPosition = wpos[i];
                float tireDia = wheelR * 2f;
                Part(pivot, PrimitiveType.Cylinder, Vector3.zero, new Vector3(tireDia, 0.11f, tireDia), new Vector3(0f, 0f, 90f), tire);
                float side = wpos[i].x > 0 ? 1f : -1f;
                Part(pivot, PrimitiveType.Cylinder, new Vector3(side * 0.115f, 0f, 0f), new Vector3(tireDia * 0.62f, 0.015f, tireDia * 0.62f), new Vector3(0f, 0f, 90f), hub);
                parts.wheels[i] = pivot;
            }
            return parts;
        }
    }
}
