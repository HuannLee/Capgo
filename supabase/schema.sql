-- =============================================================================
-- CapGo Database Schema (44 Tables + RLS + Triggers + RPCs + Storage Buckets)
-- Target: Supabase (PostgreSQL)
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Generic updated_at trigger function (for LWW offline sync)
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- =============================================================================
-- 1. CORE / USERS & SETTINGS (Phân hệ 01, 08) - 3 tables
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL DEFAULT 'Sinh viên CapGo',
  username TEXT UNIQUE,
  email TEXT,
  student_id TEXT,
  class_name TEXT,
  major TEXT DEFAULT 'Công nghệ thông tin',
  cohort TEXT DEFAULT '2024 – 2028',
  university TEXT DEFAULT 'Đại học CNTT & TT Việt - Hàn (VKU)',
  bio TEXT DEFAULT 'Học cùng nhau, tiến bộ mỗi ngày.',
  avatar_url TEXT,
  theme_mode TEXT NOT NULL DEFAULT 'light' CHECK (theme_mode IN ('light', 'dark', 'system')),
  font_scale TEXT NOT NULL DEFAULT 'medium' CHECK (font_scale IN ('small', 'medium', 'large')),
  reduce_motion BOOLEAN NOT NULL DEFAULT FALSE,
  language TEXT NOT NULL DEFAULT 'vi' CHECK (language IN ('vi', 'en', 'system')),
  privacy_settings JSONB NOT NULL DEFAULT '{"profile_visibility":"everyone","show_school_major":true,"show_email":false,"show_online":true,"filter_stranger_messages":true}'::jsonb,
  notification_settings JSONB NOT NULL DEFAULT '{"push_enabled":true,"messages":true,"friend_requests":true,"comments":true,"study_reminders":true,"sound":true,"class_remind_minutes":15,"deadline_remind_days":1,"daily_repeat":true}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.blocked_users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  blocked_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, blocked_user_id)
);

CREATE TABLE IF NOT EXISTS public.saved_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  item_type TEXT NOT NULL CHECK (item_type IN ('post', 'document', 'link')),
  reference_id UUID,
  title TEXT NOT NULL,
  subtitle TEXT,
  url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 2. FEED & NOTIFICATIONS (Phân hệ 02) - 5 tables
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  author_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  community_id UUID,
  content TEXT NOT NULL,
  topic TEXT DEFAULT 'Chia sẻ học tập',
  hashtags TEXT[] NOT NULL DEFAULT '{}',
  image_urls TEXT[] NOT NULL DEFAULT '{}',
  visibility TEXT NOT NULL DEFAULT 'class' CHECK (visibility IN ('public', 'friends', 'class', 'group')),
  likes_count INT NOT NULL DEFAULT 0,
  comments_count INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.post_likes (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id UUID NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (post_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.post_comments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id UUID NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  parent_id UUID REFERENCES public.post_comments(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  likes_count INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN ('deadline', 'message', 'like', 'comment', 'friend_request', 'document', 'grade', 'system')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  target_route TEXT,
  target_id TEXT,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.search_history (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  query TEXT NOT NULL,
  filter_class_only BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 3. CHAT, VIDEO CALL & FRIENDS (Phân hệ 03) - 7 tables
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.friendships (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  requester_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  addressee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'rejected')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (requester_id, addressee_id)
);

CREATE TABLE IF NOT EXISTS public.friend_lists (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  member_ids UUID[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.conversations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT,
  is_group BOOLEAN NOT NULL DEFAULT FALSE,
  avatar_url TEXT,
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  permissions_matrix JSONB NOT NULL DEFAULT '{"moderator":{"post":true,"poll":true,"invite":true,"pin":true,"delete":true,"change_role":false,"approve":true},"member":{"post":true,"poll":true,"invite":false,"pin":false,"delete":false,"change_role":false,"approve":false}}'::jsonb,
  last_message_text TEXT,
  last_message_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.conversation_members (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('admin', 'moderator', 'member')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'pending', 'removed')),
  unread_count INT NOT NULL DEFAULT 0,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (conversation_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  content TEXT,
  message_type TEXT NOT NULL DEFAULT 'text' CHECK (message_type IN ('text', 'image', 'file', 'poll', 'system')),
  media_urls TEXT[] NOT NULL DEFAULT '{}',
  file_name TEXT,
  file_size_bytes BIGINT,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  pin_category TEXT DEFAULT 'decision' CHECK (pin_category IN ('decision', 'document', 'general')),
  scheduled_at TIMESTAMPTZ,
  is_sent BOOLEAN NOT NULL DEFAULT TRUE,
  reactions JSONB NOT NULL DEFAULT '{}'::jsonb,
  seen_by UUID[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.group_polls (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  creator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  question TEXT NOT NULL,
  options JSONB NOT NULL DEFAULT '[]'::jsonb,
  allow_multiple BOOLEAN NOT NULL DEFAULT FALSE,
  is_anonymous BOOLEAN NOT NULL DEFAULT FALSE,
  closes_at TIMESTAMPTZ,
  is_closed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.call_sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  initiator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'ringing' CHECK (status IN ('ringing', 'active', 'ended', 'missed')),
  participant_ids UUID[] NOT NULL DEFAULT '{}',
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  ended_at TIMESTAMPTZ,
  duration_seconds INT NOT NULL DEFAULT 0,
  quality_rating INT CHECK (quality_rating BETWEEN 1 AND 5),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 4. COMMUNITY & CAMPUS LIFE (Phân hệ 04) - 9 tables
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.communities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'academic' CHECK (category IN ('academic', 'hobby', 'recommended')),
  description TEXT NOT NULL,
  rules TEXT,
  members_count INT NOT NULL DEFAULT 0,
  weekly_posts_count INT NOT NULL DEFAULT 0,
  requires_approval BOOLEAN NOT NULL DEFAULT TRUE,
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.community_members (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  community_id UUID NOT NULL REFERENCES public.communities(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'learner' CHECK (role IN ('admin', 'learner', 'contributor')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  learning_goal TEXT,
  experience TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (community_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.content_reports (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  post_id UUID REFERENCES public.posts(id) ON DELETE SET NULL,
  reason TEXT NOT NULL CHECK (reason IN ('spam', 'harassment', 'academic_dishonesty', 'other')),
  description TEXT,
  evidence_url TEXT,
  hide_from_reporter BOOLEAN NOT NULL DEFAULT TRUE,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'resolved')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.campus_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'WORKSHOP',
  description TEXT NOT NULL,
  speaker TEXT,
  event_date TIMESTAMPTZ NOT NULL,
  end_time TEXT,
  location TEXT NOT NULL,
  is_free BOOLEAN NOT NULL DEFAULT TRUE,
  capacity INT NOT NULL DEFAULT 100,
  remaining_slots INT NOT NULL DEFAULT 50,
  perks TEXT[] NOT NULL DEFAULT '{"Tài liệu","Chứng nhận","Kết nối"}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.event_registrations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  event_id UUID NOT NULL REFERENCES public.campus_events(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  student_code TEXT NOT NULL,
  email TEXT NOT NULL,
  ticket_type TEXT NOT NULL DEFAULT 'student' CHECK (ticket_type IN ('student', 'guest')),
  qr_code TEXT NOT NULL UNIQUE,
  checked_in BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (event_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.campus_locations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  zone TEXT NOT NULL CHECK (zone IN ('academic', 'service', 'parking')),
  building_code TEXT,
  description TEXT,
  operating_hours TEXT DEFAULT '06:30 – 21:00',
  floor_info TEXT,
  map_x DOUBLE PRECISION NOT NULL DEFAULT 0.5,
  map_y DOUBLE PRECISION NOT NULL DEFAULT 0.5,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.study_rooms (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  building TEXT NOT NULL,
  capacity_range TEXT NOT NULL,
  facilities TEXT[] NOT NULL DEFAULT '{}',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.room_bookings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  room_id UUID NOT NULL REFERENCES public.study_rooms(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  booking_date DATE NOT NULL,
  time_slot TEXT NOT NULL,
  purpose TEXT DEFAULT 'Học nhóm CapGo',
  status TEXT NOT NULL DEFAULT 'confirmed' CHECK (status IN ('confirmed', 'cancelled')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.lost_found_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  item_type TEXT NOT NULL CHECK (item_type IN ('lost', 'found')),
  title TEXT NOT NULL,
  location TEXT NOT NULL,
  occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  description TEXT NOT NULL,
  image_url TEXT,
  is_resolved BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 5. ACADEMIC, TOOLS & GRADES (Phân hệ 05) - 11 tables
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.schedule_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  notes TEXT,
  location TEXT,
  icon_name TEXT DEFAULT 'calendar',
  color_hex TEXT DEFAULT '#A77751',
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ,
  remind_minutes_before INT NOT NULL DEFAULT 15,
  repeat_rule TEXT NOT NULL DEFAULT 'none' CHECK (repeat_rule IN ('none', 'daily', 'weekdays', 'weekends', 'weekly', 'biweekly', 'monthly', 'quarterly', 'semiannually', 'yearly')),
  participants TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.semesters (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  academic_year TEXT NOT NULL,
  target_gpa DOUBLE PRECISION NOT NULL DEFAULT 3.30,
  is_current BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.courses (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  semester_id UUID REFERENCES public.semesters(id) ON DELETE SET NULL,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  credits INT NOT NULL DEFAULT 3,
  is_mandatory BOOLEAN NOT NULL DEFAULT TRUE,
  instructor TEXT,
  schedule_slot TEXT,
  room TEXT,
  completion_percent INT NOT NULL DEFAULT 0,
  meet_url TEXT,
  syllabus_info TEXT,
  -- Grade components & weights JSON: {attendance:{score,weight}, project:{score,weight}, midterm:{score,weight}, final:{score,weight}}
  grade_components JSONB NOT NULL DEFAULT '{"attendance":{"score":9.0,"weight":10},"project":{"score":8.0,"weight":20},"midterm":{"score":8.5,"weight":20},"final":{"score":8.8,"weight":50}}'::jsonb,
  final_score_10 DOUBLE PRECISION,
  gpa_4 DOUBLE PRECISION,
  letter_grade TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.exams (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id UUID REFERENCES public.courses(id) ON DELETE SET NULL,
  course_code TEXT NOT NULL,
  course_name TEXT NOT NULL,
  exam_type TEXT NOT NULL DEFAULT 'KIỂM TRA GIỮA KỲ',
  exam_date TIMESTAMPTZ NOT NULL,
  duration_minutes INT NOT NULL DEFAULT 90,
  weight_percent INT NOT NULL DEFAULT 40,
  exam_format TEXT NOT NULL DEFAULT 'Tự luận',
  room TEXT,
  seat_number TEXT,
  topics JSONB NOT NULL DEFAULT '[]'::jsonb,
  checklist JSONB NOT NULL DEFAULT '["Thẻ sinh viên & giấy tờ tùy thân","Bút viết, thước và máy tính cơ bản"]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.deadlines (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id UUID REFERENCES public.courses(id) ON DELETE SET NULL,
  course_name TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  due_at TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL DEFAULT 'todo' CHECK (status IN ('todo', 'in_progress', 'submitted', 'overdue')),
  instructor_file_url TEXT,
  submission_file_name TEXT,
  submission_file_url TEXT,
  submitted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.study_sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id UUID REFERENCES public.courses(id) ON DELETE SET NULL,
  topic TEXT NOT NULL,
  mode TEXT NOT NULL DEFAULT 'focus' CHECK (mode IN ('focus', 'short_break', 'long_break')),
  duration_minutes INT NOT NULL DEFAULT 25,
  completed BOOLEAN NOT NULL DEFAULT TRUE,
  ambient_sound TEXT DEFAULT 'rain',
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.flashcard_decks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_name TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  retention_percent INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.flashcards (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  deck_id UUID NOT NULL REFERENCES public.flashcard_decks(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  front_text TEXT NOT NULL,
  back_text TEXT NOT NULL,
  tags TEXT[] NOT NULL DEFAULT '{}',
  difficulty TEXT NOT NULL DEFAULT 'medium' CHECK (difficulty IN ('easy', 'medium', 'hard')),
  ease_factor DOUBLE PRECISION NOT NULL DEFAULT 2.5,
  interval_days INT NOT NULL DEFAULT 1,
  next_review_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.quiz_questions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  course_name TEXT NOT NULL,
  question TEXT NOT NULL,
  options JSONB NOT NULL,
  correct_index INT NOT NULL,
  explanation TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.documents (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id UUID REFERENCES public.courses(id) ON DELETE SET NULL,
  course_name TEXT,
  folder_name TEXT DEFAULT 'Tài liệu học kỳ I',
  title TEXT NOT NULL,
  doc_type TEXT NOT NULL CHECK (doc_type IN ('pdf', 'note', 'mindmap', 'ocr', 'other')),
  file_url TEXT,
  content_text TEXT,
  mindmap_json JSONB,
  annotations_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  bookmarks INT[] NOT NULL DEFAULT '{}',
  tags TEXT[] NOT NULL DEFAULT '{}',
  access_level TEXT NOT NULL DEFAULT 'private' CHECK (access_level IN ('private', 'friends', 'class')),
  is_saved BOOLEAN NOT NULL DEFAULT FALSE,
  ocr_latency_ms INT,
  page_count INT NOT NULL DEFAULT 1,
  current_page INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.document_versions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  document_id UUID NOT NULL REFERENCES public.documents(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  version_number INT NOT NULL,
  summary TEXT NOT NULL,
  content_snapshot TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 6. STUDENT FINANCE (Phân hệ 06) - 8 tables
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN ('expense', 'income')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  category TEXT NOT NULL CHECK (category IN ('Ăn uống', 'Nhà trọ', 'Học phí', 'Giải trí', 'Di chuyển', 'Mua sắm', 'Sức khỏe', 'Thu nhập', 'Khác')),
  note TEXT,
  merchant_name TEXT,
  receipt_image_url TEXT,
  ocr_raw_text TEXT,
  ocr_latency_ms INT,
  transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.budgets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category TEXT NOT NULL,
  month_key TEXT NOT NULL, -- e.g. '2026-10'
  limit_amount BIGINT NOT NULL CHECK (limit_amount > 0),
  alert_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  alert_threshold_percent INT NOT NULL DEFAULT 80,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, category, month_key)
);

CREATE TABLE IF NOT EXISTS public.savings_goals (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  target_amount BIGINT NOT NULL CHECK (target_amount > 0),
  current_amount BIGINT NOT NULL DEFAULT 0,
  target_date DATE NOT NULL,
  monthly_suggestion BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.recurring_transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'expense' CHECK (type IN ('expense', 'income')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  category TEXT NOT NULL,
  frequency TEXT NOT NULL CHECK (frequency IN ('weekly', 'monthly')),
  day_of_period INT NOT NULL DEFAULT 1,
  next_due_date DATE NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.group_funds (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  creator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  group_name TEXT NOT NULL,
  balance BIGINT NOT NULL DEFAULT 0,
  member_names TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.group_fund_entries (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  fund_id UUID NOT NULL REFERENCES public.group_funds(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  member_name TEXT NOT NULL,
  entry_type TEXT NOT NULL CHECK (entry_type IN ('contribution', 'expense')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  description TEXT NOT NULL,
  confirmed_count INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.bill_splits (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  creator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  total_amount BIGINT NOT NULL CHECK (total_amount > 0),
  split_mode TEXT NOT NULL DEFAULT 'equal' CHECK (split_mode IN ('equal', 'amount', 'percent')),
  participants JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.debt_records (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  counterparty_name TEXT NOT NULL,
  direction TEXT NOT NULL CHECK (direction IN ('payable', 'receivable')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  description TEXT NOT NULL,
  due_date DATE,
  is_settled BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 7. GAMES (Phân hệ 07) - 1 table
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.game_scores (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  player_name TEXT NOT NULL,
  game_type TEXT NOT NULL CHECK (game_type IN ('xo', 'sliding_puzzle')),
  mode_or_size TEXT NOT NULL, -- e.g. 'medium', '3x3', '4x4', '5x5'
  duration_seconds INT NOT NULL DEFAULT 0,
  moves_count INT NOT NULL DEFAULT 0,
  score INT NOT NULL DEFAULT 0,
  won BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- INDEXES FOR PERFORMANCE
-- =============================================================================
CREATE INDEX IF NOT EXISTS idx_posts_created_at ON public.posts(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_conv ON public.messages(conversation_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_schedule_user_time ON public.schedule_events(user_id, start_time);
CREATE INDEX IF NOT EXISTS idx_deadlines_user_due ON public.deadlines(user_id, due_at);
CREATE INDEX IF NOT EXISTS idx_transactions_user_date ON public.transactions(user_id, transaction_date DESC);
CREATE INDEX IF NOT EXISTS idx_game_scores_type ON public.game_scores(game_type, mode_or_size, duration_seconds ASC);

-- =============================================================================
-- AUTO-CREATE PROFILE ON SIGN UP + UPDATED_AT TRIGGERS
-- =============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, username, email, student_id, class_name, major, university)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'Sinh viên CapGo'),
    COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1) || '_' || substr(NEW.id::text, 1, 4)),
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'student_id', 'SV240001'),
    COALESCE(NEW.raw_user_meta_data->>'class_name', 'CNTT 24A'),
    COALESCE(NEW.raw_user_meta_data->>'major', 'Công nghệ thông tin'),
    COALESCE(NEW.raw_user_meta_data->>'university', 'Đại học CNTT & TT Việt - Hàn (VKU)')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOR tbl IN
    SELECT tablename FROM pg_tables
    WHERE schemaname = 'public'
      AND tablename IN (
        'profiles','blocked_users','saved_items','posts','post_comments','notifications',
        'search_history','friendships','friend_lists','conversations','conversation_members',
        'messages','group_polls','call_sessions','communities','community_members',
        'content_reports','campus_events','event_registrations','campus_locations',
        'study_rooms','room_bookings','lost_found_items','schedule_events','semesters',
        'courses','exams','deadlines','study_sessions','flashcard_decks','flashcards',
        'quiz_questions','documents','document_versions','transactions','budgets',
        'savings_goals','recurring_transactions','group_funds','group_fund_entries',
        'bill_splits','debt_records','game_scores'
      )
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_updated_at_%I ON public.%I;', tbl, tbl);
    EXECUTE format('CREATE TRIGGER trg_updated_at_%I BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();', tbl, tbl);
  END LOOP;
END $$;

-- =============================================================================
-- ACCOUNT DELETION RPC (Required by Week 12 App Store & Play Store Rubric)
-- =============================================================================
CREATE OR REPLACE FUNCTION public.delete_my_account()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  uid UUID := auth.uid();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;
  DELETE FROM public.profiles WHERE id = uid;
  DELETE FROM auth.users WHERE id = uid;
END;
$$;

-- =============================================================================
-- ROW-LEVEL SECURITY (RLS) POLICIES
-- =============================================================================
DO $$
DECLARE
  t TEXT;
BEGIN
  FOR t IN
    SELECT tablename FROM pg_tables WHERE schemaname = 'public'
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY;', t);
  END LOOP;
END $$;

-- Explicit schema & table grants (required for newer Supabase publishable keys)
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

-- 1. Profiles: authenticated users can read profiles; users manage own profile
CREATE POLICY "Profiles readable by authenticated" ON public.profiles
  FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Users manage own profile" ON public.profiles
  FOR ALL TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- 2. Personal user_id-scoped tables (Strict owner-only RLS)
DO $$
DECLARE
  t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'blocked_users','saved_items','notifications','search_history','friend_lists',
    'room_bookings','schedule_events','semesters','courses','exams','deadlines',
    'study_sessions','flashcard_decks','flashcards','documents','document_versions',
    'transactions','budgets','savings_goals','recurring_transactions','debt_records'
  ]
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS "Owner full access" ON public.%I;', t);
    EXECUTE format(
      'CREATE POLICY "Owner full access" ON public.%I FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);',
      t
    );
  END LOOP;
END $$;

-- 3. Social Feed & Campus Public/Authenticated Tables
CREATE POLICY "Posts readable by authenticated" ON public.posts
  FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Authors manage own posts" ON public.posts
  FOR ALL TO authenticated USING (auth.uid() = author_id) WITH CHECK (auth.uid() = author_id);

CREATE POLICY "Likes readable by authenticated" ON public.post_likes
  FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Users manage own likes" ON public.post_likes
  FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Comments readable by authenticated" ON public.post_comments
  FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Authors manage own comments" ON public.post_comments
  FOR ALL TO authenticated USING (auth.uid() = author_id) WITH CHECK (auth.uid() = author_id);

CREATE POLICY "Friendships visible to participants" ON public.friendships
  FOR ALL TO authenticated
  USING (auth.uid() = requester_id OR auth.uid() = addressee_id)
  WITH CHECK (auth.uid() = requester_id OR auth.uid() = addressee_id);

-- 4. Group Chat, Polls & Video Calls (Non-recursive Member-scoped RLS)
CREATE OR REPLACE FUNCTION public.is_conversation_member(conv_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.conversation_members cm
    WHERE cm.conversation_id = conv_id AND cm.user_id = auth.uid()
  );
$$;

CREATE OR REPLACE FUNCTION public.is_conversation_admin(conv_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.conversation_members cm
    WHERE cm.conversation_id = conv_id
      AND cm.user_id = auth.uid()
      AND cm.role IN ('admin', 'moderator')
  );
$$;

DROP POLICY IF EXISTS "Members view conversations" ON public.conversations;
CREATE POLICY "Members view conversations" ON public.conversations
  FOR SELECT TO authenticated USING (
    created_by = auth.uid() OR public.is_conversation_member(id)
  );
DROP POLICY IF EXISTS "Users create conversations" ON public.conversations;
CREATE POLICY "Users create conversations" ON public.conversations
  FOR INSERT TO authenticated WITH CHECK (auth.uid() = created_by);
DROP POLICY IF EXISTS "Admins update conversations" ON public.conversations;
DROP POLICY IF EXISTS "Members update conversations" ON public.conversations;
CREATE POLICY "Members update conversations" ON public.conversations
  FOR UPDATE TO authenticated USING (
    created_by = auth.uid() OR public.is_conversation_member(id)
  );

DROP POLICY IF EXISTS "Members view membership" ON public.conversation_members;
CREATE POLICY "Members view membership" ON public.conversation_members
  FOR SELECT TO authenticated USING (
    user_id = auth.uid() OR public.is_conversation_member(conversation_id)
  );
DROP POLICY IF EXISTS "Members manage membership" ON public.conversation_members;
CREATE POLICY "Members manage membership" ON public.conversation_members
  FOR ALL TO authenticated USING (
    user_id = auth.uid() OR public.is_conversation_admin(conversation_id)
  ) WITH CHECK (TRUE);

DROP POLICY IF EXISTS "Members access messages" ON public.messages;
CREATE POLICY "Members access messages" ON public.messages
  FOR ALL TO authenticated USING (
    public.is_conversation_member(conversation_id)
  ) WITH CHECK (auth.uid() = sender_id);

DROP POLICY IF EXISTS "Members access group polls" ON public.group_polls;
CREATE POLICY "Members access group polls" ON public.group_polls
  FOR ALL TO authenticated USING (
    public.is_conversation_member(conversation_id)
  ) WITH CHECK (auth.uid() = creator_id);

DROP POLICY IF EXISTS "Members access call sessions" ON public.call_sessions;
CREATE POLICY "Members access call sessions" ON public.call_sessions
  FOR ALL TO authenticated USING (
    public.is_conversation_member(conversation_id)
  ) WITH CHECK (auth.uid() = initiator_id);

-- 5. Communities, Events, Campus, Finance Group & Games
CREATE POLICY "Communities readable" ON public.communities FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Communities insertable" ON public.communities FOR INSERT TO authenticated WITH CHECK (TRUE);

CREATE POLICY "Community members readable" ON public.community_members FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Users manage own community request" ON public.community_members
  FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users manage own reports" ON public.content_reports
  FOR ALL TO authenticated USING (auth.uid() = reporter_id) WITH CHECK (auth.uid() = reporter_id);

CREATE POLICY "Campus events readable" ON public.campus_events FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Users manage own event registrations" ON public.event_registrations
  FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Campus locations readable" ON public.campus_locations FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Study rooms readable" ON public.study_rooms FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Quiz questions readable" ON public.quiz_questions FOR SELECT TO authenticated USING (TRUE);

CREATE POLICY "Lost found readable" ON public.lost_found_items FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Users manage own lost found" ON public.lost_found_items
  FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Group funds accessible by authenticated" ON public.group_funds
  FOR ALL TO authenticated USING (TRUE) WITH CHECK (auth.uid() = creator_id);
CREATE POLICY "Group fund entries accessible by authenticated" ON public.group_fund_entries
  FOR ALL TO authenticated USING (TRUE) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Bill splits accessible by creator" ON public.bill_splits
  FOR ALL TO authenticated USING (auth.uid() = creator_id) WITH CHECK (auth.uid() = creator_id);

CREATE POLICY "Game scores readable for leaderboard" ON public.game_scores FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY "Users insert own game scores" ON public.game_scores
  FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- =============================================================================
-- SUPABASE STORAGE BUCKETS (6 Buckets)
-- =============================================================================
INSERT INTO storage.buckets (id, name, public) VALUES
  ('avatars', 'avatars', TRUE),
  ('post-images', 'post-images', TRUE),
  ('chat-media', 'chat-media', FALSE),
  ('documents', 'documents', FALSE),
  ('receipts', 'receipts', FALSE),
  ('lost-found', 'lost-found', TRUE)
ON CONFLICT (id) DO NOTHING;

-- RLS Policies cho Supabase Storage (avatars, post-images, lost-found)
DROP POLICY IF EXISTS "Public buckets readable" ON storage.objects;
CREATE POLICY "Public buckets readable" ON storage.objects
  FOR SELECT USING (bucket_id IN ('avatars', 'post-images', 'lost-found'));

DROP POLICY IF EXISTS "Authenticated users upload own media" ON storage.objects;
CREATE POLICY "Authenticated users upload own media" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id IN ('avatars', 'post-images', 'lost-found')
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Authenticated users update own media" ON storage.objects;
CREATE POLICY "Authenticated users update own media" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id IN ('avatars', 'post-images', 'lost-found')
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Authenticated users delete own media" ON storage.objects;
CREATE POLICY "Authenticated users delete own media" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id IN ('avatars', 'post-images', 'lost-found')
    AND auth.uid()::text = (storage.foldername(name))[1]
  );
