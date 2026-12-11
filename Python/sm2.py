from supermemo2 import first_review, review
from datetime import datetime

now_utc = datetime.utcnow()

def process_review(quality: int, repetitions: int, ease_factor: float, interval: int, has_reviews: bool):
    if not has_reviews:
        final_review = first_review(quality, now_utc)
    else:
        final_review = review(quality, ease_factor, interval, repetitions, now_utc)
    return final_review


