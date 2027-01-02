# BERT and DistilBERT: How a Smaller Model Learns from a Bigger One

Read these two sentences:

- She sat on the **bank** of the river.
- She deposited money in the **bank**.

You know which "bank" is which because you read the words around it. **BERT** made computers much better at this. **DistilBERT** then showed that a far smaller model could do nearly the same job.

This article explains how both work, how they differ, and when to choose each one.

## 1. What is BERT?

BERT stands for *Bidirectional Encoder Representations from Transformers*. Google researchers introduced it in 2018 in [this paper](https://arxiv.org/abs/1810.04805).

- **Bidirectional:** each word is interpreted using the words on both its left and its right.
- **Encoder:** BERT turns text into vectors that capture meaning. It is built to understand text, not to write long passages.
- **Transformer:** the underlying neural network, which uses *self-attention* to decide how strongly each word relates to every other word.

Older word embeddings such as Word2Vec give "bank" a single fixed vector. BERT gives it a different vector in each sentence.

### How BERT is trained

**Pre-training** uses large amounts of unlabelled text and two tasks:

1. **Masked Language Modelling (MLM):** some words are hidden and BERT predicts them, as in `The cat sat on the [MASK]`.
2. **Next Sentence Prediction (NSP):** BERT decides whether the second sentence really followed the first.

**Fine-tuning** then adds a small output layer and trains the model on a specific task, such as spam detection, using a much smaller labelled dataset.

## 2. Why make it smaller?

BERT-base has about 110 million parameters. That means more memory, slower predictions and higher running costs, which is a problem on phones, small servers and real-time applications.

## 3. What is DistilBERT?

DistilBERT was released by Hugging Face in 2019. [Its paper](https://arxiv.org/abs/1910.01108) reports that, compared with BERT-base, it is:

- about **40% smaller**
- about **60% faster**
- able to keep about **97%** of BERT's language understanding performance

### What changed in the architecture

| Feature | BERT-base | DistilBERT |
|---|---|---|
| Transformer layers | 12 | 6 |
| Hidden size | 768 | 768 |
| Attention heads | 12 | 12 |
| Parameters | ~110 million | ~66 million |
| Token-type embeddings | Yes | Removed |
| Pooler layer | Yes | Removed |
| Pre-training | MLM + NSP | MLM + distillation |

DistilBERT does not start from random weights. Its six layers are initialised by copying every second layer from BERT.

## 4. Knowledge distillation

Distillation trains a small **student** model to imitate a large **teacher** model. Here, BERT is the teacher.

Suppose the hidden word is in `The cat sat on the [MASK]`. The normal training label only says that the answer is "mat". The teacher might give this instead:

```
mat: 0.60   sofa: 0.25   floor: 0.14   equation: 0.01
```

*(Illustrative numbers.)* These **soft targets** tell the student that "sofa" is a sensible guess and "equation" is not. That is much richer than a single correct answer.

### Temperature

Teachers are often very confident, which hides the smaller probabilities. Dividing the raw scores (logits) by a **temperature** `T` before softmax spreads them out. For the logits `[4.0, 2.0, 0.5]`:

| Temperature | Class 1 | Class 2 | Class 3 |
|---|---|---|---|
| T = 1 | 0.858 | 0.116 | 0.026 |
| T = 4 | 0.494 | 0.300 | 0.206 |

### The three losses

DistilBERT is trained on a combination of:

1. **Distillation loss:** match the teacher's output probabilities.
2. **MLM loss:** predict the real hidden word.
3. **Cosine embedding loss:** point the student's hidden vectors in the same direction as the teacher's.

## 5. Trying it in Python

Install the libraries first:

```
pip install torch transformers
```

### Comparing the sizes

This builds both models from their default configurations, so no weights are downloaded.

```python
from transformers import BertConfig, BertModel, DistilBertConfig, DistilBertModel

bert = BertModel(BertConfig())
distil = DistilBertModel(DistilBertConfig())

def count(model):
    return sum(p.numel() for p in model.parameters())

b, d = count(bert), count(distil)
print(f"BERT-base:  {b:,}")
print(f"DistilBERT: {d:,}")
print(f"Reduction:  {100 * (1 - d / b):.1f}%")
```

Output:

```
BERT-base:  109,482,240
DistilBERT: 66,362,880
Reduction:  39.4%
```

This agrees with the "40% smaller" claim. Half the layers does not mean half the parameters, because the word embedding table stays the same size.

### A simple distillation loss

This is a simplified version for a classification task, combining soft and hard targets.

```python
import torch
import torch.nn.functional as F

def distillation_loss(student_logits, teacher_logits, labels, T=2.0, alpha=0.5):
    soft = F.kl_div(
        F.log_softmax(student_logits / T, dim=-1),
        F.softmax(teacher_logits / T, dim=-1),
        reduction="batchmean",
    ) * (T * T)
    hard = F.cross_entropy(student_logits, labels)
    return alpha * soft + (1 - alpha) * hard

teacher = torch.tensor([[4.0, 2.0, 0.5]])
print("T=1:", F.softmax(teacher / 1, dim=-1))
print("T=4:", F.softmax(teacher / 4, dim=-1))

labels = torch.tensor([0])
good = torch.tensor([[3.8, 2.1, 0.4]])
poor = torch.tensor([[0.5, 2.0, 4.0]])
print("good student:", round(distillation_loss(good, teacher, labels).item(), 3))
print("poor student:", round(distillation_loss(poor, teacher, labels).item(), 3))
```

The student that resembles the teacher gets a loss of **0.102**. The one that disagrees gets **3.702**, so training pushes it towards the teacher.

### Using a fine-tuned DistilBERT

```python
from transformers import pipeline

classifier = pipeline(
    "sentiment-analysis",
    model="distilbert/distilbert-base-uncased-finetuned-sst-2-english",
)
print(classifier("The workshop was really useful!"))
```

This downloads the model the first time and returns a label with a confidence score.

## 6. Which one should you use?

**Choose DistilBERT when:**

- you need quick responses or have limited hardware
- you are building a prototype, or training on a free GPU
- a small drop in accuracy is acceptable

**Choose BERT when:**

- accuracy matters more than speed
- you have enough computing power
- testing on your own data shows a clear gap

> A good approach is to start with DistilBERT, measure it, and move to BERT only if the results are not good enough.

## 7. Limitations of both

- Input is limited to 512 tokens, so long documents must be split.
- They are not designed for generating text like a chatbot.
- They can pick up biases from their training data, and a student can inherit them from its teacher.

## Conclusion

BERT showed the value of reading context in both directions. DistilBERT showed that much of that ability fits in a smaller model when it learns from a good teacher. The same teacher-student idea can be applied to many other neural networks.

## References

- Devlin et al., [BERT: Pre-training of Deep Bidirectional Transformers for Language Understanding](https://arxiv.org/abs/1810.04805)
- Sanh et al., [DistilBERT, a distilled version of BERT](https://arxiv.org/abs/1910.01108)
- Hugging Face, [Introducing DistilBERT](https://medium.com/huggingface/distilbert-8cf3380435b5)
