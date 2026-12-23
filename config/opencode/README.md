# OpenCode Model Usage

Default: `aivokey/deepseek-v4.1-flash`

| Model | Plan | Build | Review | Daily use |
| --- | --- | --- | --- | --- |
| `aivokey/deepseek-v4.1-flash` | Alternatif | Alternatif hemat | - | Utama (default) |
| `tokenportal/claude-opus-5-5` | Utama | Alternatif tugas berat | Utama | - |
| `tokenportal/claude-haiku-5-5` | - | - | Alternatif cepat | Alternatif cepat |
| `tokenportal/gpt-6.1-terra` | Alternatif hemat | Alternatif hemat | - | Alternatif |
| `tokenportal/gpt-6.3-astra` | Alternatif | Utama | Alternatif cross-check | - |

Catatan:
- Plan dan review pakai Opus untuk reasoning ketat; Astra untuk sudut pandang kedua.
- Build pakai Astra untuk implementasi panjang; Terra atau DeepSeek untuk hemat.
- Daily pakai DeepSeek sebagai default; Haiku atau Terra saat butuh vision atau output panjang.
