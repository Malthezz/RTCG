using UnityEngine;

public class RotateObject : MonoBehaviour
{
    [SerializeField] private float speed = 10f;


    void Update()
    {
        transform.Rotate(Vector3.up * speed * Time.deltaTime);
    }
}
