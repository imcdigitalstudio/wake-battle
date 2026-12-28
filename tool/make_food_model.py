"""Turns Google's free food photo model (AIY food V1, Apache 2.0) into a Core ML file.

Runs on GitHub (it needs TensorFlow). Output: build/food.mlmodel and build/food_labels.txt
"""
import csv, io, os, urllib.request
import numpy as np
import tensorflow as tf
import tensorflow_hub as hub
import coremltools as ct

os.makedirs('build', exist_ok=True)
raw = urllib.request.urlopen('https://www.gstatic.com/aihub/tfhub/labelmaps/aiy_food_V1_labelmap.csv', timeout=60).read().decode()
rows = list(csv.reader(io.StringIO(raw)))
labels = [r[1] for r in rows[1:]]
print('labels', len(labels), labels[:5])
open('build/food_labels.txt', 'w').write('\n'.join(labels))

layer = hub.KerasLayer('https://tfhub.dev/google/aiy/vision/classifier/food_V1/1', signature='default',
                       signature_outputs_as_dict=True)
inp = tf.keras.Input((192, 192, 3), batch_size=1, dtype=tf.float32, name='image')
out = layer(inp)['default']
model = tf.keras.Model(inp, out)
x = np.random.rand(1, 192, 192, 3).astype('float32')
print('output', model(x).shape)

ml = ct.convert(
    model,
    convert_to='neuralnetwork',
    inputs=[ct.ImageType(name='image', shape=(1, 192, 192, 3), scale=1 / 255.0)],
    classifier_config=ct.ClassifierConfig(labels),
    minimum_deployment_target=ct.target.iOS14,
)
ml = ct.models.neural_network.quantization_utils.quantize_weights(ml, nbits=16)
ml.short_description = 'AIY food V1 by Google, Apache 2.0'
ml.save('build/food.mlmodel')
print('size', os.path.getsize('build/food.mlmodel'))
