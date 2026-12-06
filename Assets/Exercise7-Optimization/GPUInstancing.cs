using System.Globalization;
using UnityEngine;

public class GPUInstancing : MonoBehaviour
{
    public Mesh mesh;
    public Material material;
    public int numObjects = 1000;

    private Vector3[] basePositions;
    private Matrix4x4[] matrices; // we need to keep track of their positions/rotations/scales through a 4x4 matrices

    void Start()
    {
        basePositions = new Vector3[numObjects];
        matrices = new Matrix4x4[numObjects];
        // Store initial positions
        for (int i = 0; i < numObjects; i++)
        {
            basePositions[i] = Random.insideUnitSphere * 10f;
        }
    }

    void Update()
    {
        float time = Time.time;

        // Recalculate matrices every frame
        for (int i = 0; i < numObjects; i++)
        {
            // Animate position up/down and rotate around Y-axis
            Vector3 pos = basePositions[i] + Vector3.up * Mathf.Sin(time + i);
            Quaternion rot = Quaternion.Euler(0, time * 50f + i, 0);

            matrices[i] = Matrix4x4.TRS(pos, rot, Vector3.one);
        }

        // Draw instances at their updated locations
        Graphics.DrawMeshInstanced(mesh, 0, material, matrices);
    }
}
