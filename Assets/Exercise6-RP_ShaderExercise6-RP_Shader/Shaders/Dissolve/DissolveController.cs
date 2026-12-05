using UnityEngine;

public class DissolveController : MonoBehaviour
{
    public float duration = 2f;
    Material mat;
    float t;

    void Start() => mat = GetComponent<Renderer>().material;

    void Update()
    {
        t = Mathf.Repeat(t + Time.deltaTime / duration, 1f);
        mat.SetFloat("_Progress", t);
    }
}