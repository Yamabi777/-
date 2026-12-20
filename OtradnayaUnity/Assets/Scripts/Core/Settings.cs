using UnityEngine;

namespace Otradnaya
{
    /// <summary>Пользовательские настройки (PlayerPrefs).</summary>
    public static class Settings
    {
        public static float Fov
        {
            get { return PlayerPrefs.GetFloat("otr_fov", 68f); }
            set { PlayerPrefs.SetFloat("otr_fov", value); }
        }
        public static float MouseSens
        {
            get { return PlayerPrefs.GetFloat("otr_sens", 1f); }
            set { PlayerPrefs.SetFloat("otr_sens", value); }
        }
        public static bool InvertY
        {
            get { return PlayerPrefs.GetInt("otr_invy", 0) == 1; }
            set { PlayerPrefs.SetInt("otr_invy", value ? 1 : 0); }
        }
        public static float Volume
        {
            get { return PlayerPrefs.GetFloat("otr_vol", 0.85f); }
            set { PlayerPrefs.SetFloat("otr_vol", value); }
        }
        public static int Quality
        {
            get { return PlayerPrefs.GetInt("otr_quality", 1); }
            set { PlayerPrefs.SetInt("otr_quality", value); }
        }
        public static void Apply()
        {
            AudioListener.volume = Mathf.Clamp01(Volume);
        }
        public static void Save()
        {
            PlayerPrefs.Save();
        }
    }
}
