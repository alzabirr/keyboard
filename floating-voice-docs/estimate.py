"""Planning only. No external dependencies."""
import argparse
import math
p = argparse.ArgumentParser()
p.add_argument('--hours', type=float, default=4)
p.add_argument('--rate', type=float, default=500)
p.add_argument('--extra', type=float, default=20)
p.add_argument('--japanese', action='store_true')
a = p.parse_args()
if not (0 < a.hours <= 24 and a.rate >= 0 and a.extra >= 0):
    p.error('Check daily hours, hourly rate and extra MB')
mb = 35.8 + 33.4 + 1.94 + (38.8 if a.japanese else 0)
print(f'Models {mb:.2f} MB, illustrative total {mb+a.extra:.2f} MB')
for h in (84,160):
    print(f'{h} hours, {math.ceil(h/a.hours)} days, {math.ceil(h*1.2/a.hours)} days with buffer, {h*a.rate:,.0f} BDT before buffer')

