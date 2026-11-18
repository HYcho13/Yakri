-- Supports ON DELETE SET NULL without scanning all retained request keys.
create index demo_inquiry_request_keys_inquiry_id_idx
  on yakri_private.demo_inquiry_request_keys(inquiry_id);
