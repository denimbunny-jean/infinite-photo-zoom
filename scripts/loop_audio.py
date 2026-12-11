"""Make a closed audio loop from stereo or mono signed 16-bit PCM WAV."""
import argparse
from array import array
from math import cos, pi
import sys
import wave

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('source')
parser.add_argument('output')
parser.add_argument('--start', type=float, required=True, help='start point in the source, in seconds')
parser.add_argument('--duration', type=float, required=True, help='target video duration, in seconds')
parser.add_argument('--splice', type=float, nargs=3, action='append', required=True,
                    metavar=('AT_SOURCE', 'JUMP_BACK', 'FADE'),
                    help='source time at the center of the splice, backward jump, and crossfade width, in seconds')
args = parser.parse_args()

with wave.open(args.source, 'rb') as source_file:
    if source_file.getsampwidth() != 2:
        parser.error('source must be 16-bit PCM WAV')
    rate = source_file.getframerate()
    channels = source_file.getnchannels()
    source_count = source_file.getnframes()
    source = array('h', source_file.readframes(source_count))
if sys.byteorder == 'big':
    source.byteswap()

start = round(args.start * rate)
if start < 0 or args.duration <= 0:
    parser.error('start must be nonnegative and duration must be positive')
nominal_count = 0
source_cursor = start
output_cursor = 0
seams = []
for at, jump, width in args.splice:
    at, jump, width = (round(v * rate) for v in (at, jump, width))
    if jump <= 0 or width < 2:
        parser.error('each splice needs a positive jump and crossfade width')
    center = at - start + nominal_count
    if (at - width / 2 < source_cursor or at + width / 2 + 1 >= source_count
            or at - jump - width / 2 < 0 or center - width / 2 < output_cursor):
        parser.error('splice falls outside the source or overlaps a previous splice')
    seams.append((center, jump, width))
    source_cursor = at - jump + width / 2
    output_cursor = center + width / 2
    nominal_count += jump
output_count = round(args.duration * rate)
if start <= source_cursor or start + 1 >= source_count or output_count < 1:
    parser.error('after the last splice, audio must be able to travel forward to the loop start point')

def sample(position, channel):
    integer = int(position)
    offset = integer * channels + channel
    a = source[offset]
    b = source[offset + channels]
    return a + (b - a) * (position - integer)

output = array('h')
seam_index = 0
applied_jump = 0
for i in range(output_count):
    time = i * nominal_count / output_count
    while seam_index < len(seams):
        center, jump, width = seams[seam_index]
        if time < center + width / 2:
            break
        applied_jump += jump
        seam_index += 1
    position = start + time - applied_jump
    weight = 0.0
    if seam_index < len(seams) and time > center - width / 2:
        weight = (1 - cos(pi * ((time - center) / width + 0.5))) / 2
    for channel in range(channels):
        value = sample(position, channel)
        if weight:
            value += weight * (sample(position - jump, channel) - value)
        output.append(round(value))

if sys.byteorder == 'big':
    output.byteswap()
with wave.open(args.output, 'wb') as target:
    target.setparams((channels, 2, rate, 0, 'NONE', 'not compressed'))
    target.writeframes(output.tobytes())
