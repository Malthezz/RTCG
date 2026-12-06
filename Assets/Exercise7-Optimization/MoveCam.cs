using UnityEngine;

public class MoveCam : MonoBehaviour
{
    private float speed = 5f;


    void Update()
    {
        MoveCamera();
    }

    private void MoveCamera()
    {
        float moveHorizontal = Input.GetAxis("Horizontal");
        float moveVertical = Input.GetAxis("Vertical");

        Vector3 movement = new Vector3(moveHorizontal, 0.0f, moveVertical);
        transform.Translate(movement * speed * Time.deltaTime);
    }
}
