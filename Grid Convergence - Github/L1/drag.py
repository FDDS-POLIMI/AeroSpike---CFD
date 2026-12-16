import pandas as pd
import matplotlib.pyplot as plt

df = pd.read_csv("history_M7.csv", skipinitialspace=True)
df.columns = df.columns.str.strip().str.strip('"').str.strip()

plt.figure(figsize=(10, 5))
plt.plot(df["Inner_Iter"], df["CD"], linewidth=1.2)

plt.xlabel("Iteration")
plt.ylabel(r"$C_D$")
plt.title("Mach 7 — Drag coefficient convergence")
plt.grid(True, alpha=0.3)
plt.tight_layout()

plt.savefig("CD_history_M7.png", dpi=300)
plt.show()