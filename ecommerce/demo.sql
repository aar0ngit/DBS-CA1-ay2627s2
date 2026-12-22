-- Run once on a fresh restore with empty review and comment tables.
BEGIN;
CALL create_review(2,5,5,'The cap stayed dry in my gym bag and the grip works well on a run.');
CALL create_review(3,5,4,'Easy to carry. I would prefer a slightly wider opening for ice.');
CALL create_review(4,11,4,'The matte finish is easy to grip.');
CALL create_comment(3,1,NULL,'Does it fit a standard bike cage?');
CALL create_comment(2,1,1,'Yes, it fits the cage on my commuter bike.');
CALL create_comment(4,1,2,'Thanks, that helps me choose the size.');
COMMIT;
