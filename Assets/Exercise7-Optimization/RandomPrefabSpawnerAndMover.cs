using UnityEngine;

public class PrefabSpawner : MonoBehaviour
{
    [SerializeField] private GameObject LegoCar;
    [SerializeField] private int rows = 10;
    [SerializeField] private int columns = 10;
    [SerializeField] private float spacing = 2f;

    private void Start()
    {
        for (int x = 0; x < columns; x++)
        {
            for (int z = 0; z < rows; z++)
            {
                Vector3 position = transform.position +
                    new Vector3(x * spacing, 0, z * spacing);

                Instantiate(
                    LegoCar,
                    position,
                    LegoCar.transform.rotation,
                    transform
                );
            }
        }
        LegoCar.SetActive(false);    }
}