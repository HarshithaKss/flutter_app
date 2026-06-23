# Samsung PRISM Document Classifier - Assets

## TFLite Model
Place your `model_qad_int8.tflite` file in this directory before building.

**Model Specs:**
- Name: MobileNetV2 QAD INT8
- Input:  [1, 224, 224, 3] uint8
- Output: [1, 9]           uint8
- Dequantization: scale=0.00390625, zero_point=0
- Classes (in order):
  1. Magazine Cover
  2. Movie Poster
  3. book
  4. business_cards
  5. direction_traffic_signs
  6. government_ids
  7. maps
  8. menu
  9. newspaper
