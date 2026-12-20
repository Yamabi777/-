using System.Collections.Generic;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Уличная толпа: 300 горожан ходят по тротуарам вдоль дорог; рядом с камерой используются полноценные GLB-риги (пул).</summary>
    public class Crowd : MonoBehaviour
    {
        public const int TARGET_COUNT = 300;
        public const int POOL_SIZE = 24;
        public const float ACQUIRE_RADIUS = 85f;
        public const float RELEASE_RADIUS = 102f;

        private class Agent
        {
            public Vector3[] pts;
            public float[] lens;
            public float total;
            public float s;
            public int dir;
            public float speed;
            public float pause;
            public Vector3 pos;
            public float yaw;
            public bool moving;
            public int variant;
        }

        private class PoolRig
        {
            public CharacterRig rig;
            public int agent = -1;
        }

        public int totalCount;
        public int activeRigs;
        private WorldInfo _info;
        private readonly List<Agent> _agents = new List<Agent>();
        private readonly List<PoolRig> _pool = new List<PoolRig>();
        private System.Random _rng;
        private float _assignTimer;
        private float _simAcc;
        private readonly List<int> _candIdx = new List<int>();
        private readonly List<float> _candDist = new List<float>();

        public void Setup(WorldInfo info, int count = TARGET_COUNT, int seed = 20261219)
        {
            _info = info;
            _rng = new System.Random(seed);
            var candidates = BuildCandidates(info, _rng);
            if (candidates.Count == 0) return;
            var central = new List<Candidate>();
            foreach (var c in candidates) if (c.central) central.Add(c);
            if (central.Count == 0) central = candidates;

            int variantsCount = POOL_SIZE;
            for (int i = 0; i < count; i++)
            {
                var pool = _rng.NextDouble() < 0.68 ? central : candidates;
                var cand = pool[_rng.Next(pool.Count)];
                var pts = cand.pts;
                if (_rng.NextDouble() < 0.5)
                {
                    var rev = new Vector3[pts.Length];
                    for (int k = 0; k < pts.Length; k++) rev[k] = pts[pts.Length - 1 - k];
                    pts = rev;
                }
                var lens = new float[pts.Length - 1];
                float total = 0f;
                for (int k = 0; k < pts.Length - 1; k++)
                {
                    total += Vector2.Distance(new Vector2(pts[k].x, pts[k].z), new Vector2(pts[k + 1].x, pts[k + 1].z));
                    lens[k] = total;
                }
                if (total < 4f) continue;
                var ag = new Agent();
                ag.pts = pts; ag.lens = lens; ag.total = total;
                ag.s = (float)_rng.NextDouble() * total;
                ag.dir = _rng.NextDouble() < 0.5 ? 1 : -1;
                ag.speed = 0.95f + (float)_rng.NextDouble() * 0.55f;
                ag.pause = 0f;
                ag.variant = i % variantsCount;
                ag.yaw = 0f;
                ComputePos(ag);
                _agents.Add(ag);
            }
            totalCount = _agents.Count;

            // пул полноценных анимированных ригов
            int poolCount = Mathf.Min(POOL_SIZE, totalCount);
            for (int i = 0; i < poolCount; i++)
            {
                var cd = CharacterData.MakeRandomVariant(_rng, "crowd_" + i);
                var rig = CharacterRig.Create(transform, cd, false);
                rig.gameObject.SetActive(false);
                var pr = new PoolRig();
                pr.rig = rig;
                _pool.Add(pr);
            }
            AssignRigs(GetFocus(), true);
        }

        private class Candidate
        {
            public Vector3[] pts;
            public bool central;
        }

        private static List<Candidate> BuildCandidates(WorldInfo info, System.Random rng)
        {
            var outList = new List<Candidate>();
            foreach (var r in info.roads)
            {
                if (r.type == "steps" || r.pts == null || r.pts.Length < 2) continue;
                float w = r.width;
                float offAmt = Mathf.Clamp(w * 0.5f - 0.65f, 0f, 2f);
                int i0 = 0;
                var pts2 = r.pts;
                while (i0 < pts2.Length - 1)
                {
                    var chain = new List<Vector2>();
                    chain.Add(pts2[i0]);
                    float total = 0f;
                    int j = i0 + 1;
                    float side = rng.NextDouble() < 0.5 ? 1f : -1f;
                    float off = offAmt * side + ((float)rng.NextDouble() * 2f - 1f) * 0.12f;
                    while (j < pts2.Length && chain.Count < 5)
                    {
                        Vector2 a1 = pts2[j - 1], a2 = pts2[j];
                        float seg = Vector2.Distance(a1, a2);
                        if (seg < 0.2f) { j++; continue; }
                        if (total + seg > 62f && chain.Count >= 2) break;
                        total += seg;
                        chain.Add(a2);
                        j++;
                    }
                    if (chain.Count >= 2 && total >= 9f)
                    {
                        var packed = new List<Vector3>();
                        bool ok = true;
                        for (int k = 0; k < chain.Count; k++)
                        {
                            Vector2 p = chain[k];
                            Vector2 tn;
                            if (k == 0) tn = chain[1] - chain[0];
                            else if (k == chain.Count - 1) tn = chain[k] - chain[k - 1];
                            else tn = chain[k + 1] - chain[k - 1];
                            if (tn.magnitude < 0.001f) tn = Vector2.right;
                            tn.Normalize();
                            Vector2 nrm = new Vector2(-tn.y, tn.x);
                            Vector2 wp = p + nrm * off;
                            if (wp.x < info.minX + 15f || wp.x > info.maxX - 15f || wp.y < info.minZ + 15f || wp.y > info.maxZ - 15f)
                            {
                                ok = false;
                                break;
                            }
                            packed.Add(new Vector3(wp.x, 0.025f, wp.y));
                        }
                        if (ok)
                        {
                            Vector2 mid = chain[chain.Count / 2];
                            float dCenter = Vector2.Distance(mid, new Vector2(-110f, 325f));
                            float dSq = Vector2.Distance(mid, new Vector2(-185f, 308f));
                            var c = new Candidate();
                            c.pts = packed.ToArray();
                            c.central = dCenter < 280f || dSq < 150f;
                            outList.Add(c);
                        }
                    }
                    i0 = j > i0 + 1 ? j : i0 + 1;
                }
            }
            return outList;
        }

        private static void ComputePos(Agent a)
        {
            float s = Mathf.Clamp(a.s, 0f, a.total);
            int segI = 0;
            while (segI < a.lens.Length - 1 && s > a.lens[segI]) segI++;
            float prevS = segI == 0 ? 0f : a.lens[segI - 1];
            float segLen = Mathf.Max(0.001f, a.lens[segI] - prevS);
            float t = Mathf.Clamp01((s - prevS) / segLen);
            Vector3 p0 = a.pts[segI], p1 = a.pts[segI + 1];
            Vector3 pos = Vector3.Lerp(p0, p1, t);
            Vector3 fwd = (p1 - p0) * a.dir;
            if (fwd.sqrMagnitude < 0.0001f) fwd = Vector3.forward;
            fwd.Normalize();
            a.pos = new Vector3(pos.x, 0.02f, pos.z);
            a.yaw = Mathf.Atan2(fwd.x, fwd.z) * Mathf.Rad2Deg;
        }

        private Vector3 GetFocus()
        {
            Camera cam = Camera.main;
            if (cam != null) return cam.transform.position;
            if (GameRoot.Instance != null && GameRoot.Instance.player != null) return GameRoot.Instance.player.transform.position;
            return Vector3.zero;
        }

        private void AssignRigs(Vector3 focus, bool first = false)
        {
            Vector2 f2 = new Vector2(focus.x, focus.z);
            // освобождаем далёкие
            for (int r = 0; r < _pool.Count; r++)
            {
                var pr = _pool[r];
                if (pr.agent < 0) continue;
                var ag = _agents[pr.agent];
                if (Vector2.Distance(f2, new Vector2(ag.pos.x, ag.pos.z)) > RELEASE_RADIUS)
                {
                    pr.rig.gameObject.SetActive(false);
                    pr.agent = -1;
                }
            }
            // собираем ближайших агентов в радиусе
            _candIdx.Clear();
            _candDist.Clear();
            float acq2 = ACQUIRE_RADIUS * ACQUIRE_RADIUS;
            for (int i = 0; i < _agents.Count; i++)
            {
                var ag = _agents[i];
                float dx = ag.pos.x - focus.x, dz = ag.pos.z - focus.z;
                float d2 = dx * dx + dz * dz;
                if (d2 <= acq2)
                {
                    _candIdx.Add(i);
                    _candDist.Add(d2);
                }
            }
            // выделяем риги без агентов
            var freeRigs = new List<PoolRig>();
            foreach (var pr in _pool) if (pr.agent < 0) freeRigs.Add(pr);
            if (freeRigs.Count == 0) { CountActive(); return; }
            // сортировка кандидатов по дистанции (вставками — обычно их немного)
            for (int a = 1; a < _candDist.Count; a++)
            {
                float dv = _candDist[a];
                int iv = _candIdx[a];
                int b = a - 1;
                while (b >= 0 && _candDist[b] > dv)
                {
                    _candDist[b + 1] = _candDist[b];
                    _candIdx[b + 1] = _candIdx[b];
                    b--;
                }
                _candDist[b + 1] = dv;
                _candIdx[b + 1] = iv;
            }
            int taken = 0;
            for (int c = 0; c < _candIdx.Count && taken < freeRigs.Count; c++)
            {
                int ai = _candIdx[c];
                bool used = false;
                foreach (var pr in _pool) if (pr.agent == ai) { used = true; break; }
                if (used) continue;
                var prig = freeRigs[taken];
                prig.agent = ai;
                var ag = _agents[ai];
                var rt = prig.rig.transform;
                rt.position = new Vector3(ag.pos.x, 0.03f, ag.pos.z);
                rt.rotation = Quaternion.Euler(0f, ag.yaw, 0f);
                prig.rig.gameObject.SetActive(true);
                prig.rig.CancelEmotion(false);
                prig.rig.SetLocomotion(ag.pause > 0f ? 0f : ag.speed, true, 0f);
                taken++;
            }
            CountActive();
        }

        private void CountActive()
        {
            int n = 0;
            foreach (var pr in _pool) if (pr.agent >= 0 && pr.rig != null && pr.rig.gameObject.activeSelf) n++;
            activeRigs = n;
        }

        private void Update()
        {
            if (_agents.Count == 0) return;
            float dt = Time.deltaTime;
            if (dt <= 0f) return;
            // симуляция агентов с шагом ~30 Гц
            _simAcc += dt;
            if (_simAcc >= 0.033f)
            {
                float step = Mathf.Min(_simAcc, 0.1f);
                _simAcc = 0f;
                for (int i = 0; i < _agents.Count; i++)
                {
                    var a = _agents[i];
                    if (a.pause > 0f)
                    {
                        a.pause -= step;
                        a.moving = false;
                        continue;
                    }
                    // редкая пауза по пути
                    if (_rng.NextDouble() < 0.0025)
                    {
                        a.pause = 1.0f + (float)_rng.NextDouble() * 2.2f;
                        a.moving = false;
                        continue;
                    }
                    a.moving = true;
                    a.s += a.dir * a.speed * step;
                    if (a.s >= a.total)
                    {
                        a.s = a.total - (a.s - a.total);
                        a.dir = -1;
                        a.pause = 0.7f + (float)_rng.NextDouble() * 1.8f;
                    }
                    else if (a.s <= 0f)
                    {
                        a.s = -a.s;
                        a.dir = 1;
                        a.pause = 0.7f + (float)_rng.NextDouble() * 1.8f;
                    }
                    a.s = Mathf.Clamp(a.s, 0f, a.total);
                    ComputePos(a);
                }
            }
            // привязка ригов
            _assignTimer -= dt;
            Vector3 focus = GetFocus();
            if (_assignTimer <= 0f)
            {
                _assignTimer = 0.3f;
                AssignRigs(focus);
            }
            // обновление видимых ригов
            foreach (var pr in _pool)
            {
                if (pr.agent < 0) continue;
                var ag = _agents[pr.agent];
                var rt = pr.rig.transform;
                rt.position = new Vector3(ag.pos.x, 0.03f, ag.pos.z);
                float curYaw = rt.eulerAngles.y;
                float ny = Mathf.MoveTowardsAngle(curYaw, ag.yaw, 360f * dt);
                rt.rotation = Quaternion.Euler(0f, ny, 0f);
                pr.rig.SetLocomotion(ag.moving ? ag.speed : 0f, true, 0f);
            }
        }
    }
}
