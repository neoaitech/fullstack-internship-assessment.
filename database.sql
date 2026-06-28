-- ============================================
-- STEP 1: DROP ALL EXISTING TABLES
-- ============================================
DROP TABLE IF EXISTS event_registrations CASCADE;
DROP TABLE IF EXISTS event_favorites CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS events CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS event_categories CASCADE;

-- ============================================
-- STEP 2: CREATE TABLES
-- ============================================

-- Users table (NO foreign key to auth.users!)
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name TEXT NOT NULL,
    username TEXT UNIQUE,
    avatar_url TEXT,
    bio TEXT,
    department TEXT,
    year_of_study INTEGER,
    is_verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Events table
CREATE TABLE events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    category TEXT NOT NULL,
    event_type TEXT NOT NULL,
    venue TEXT,
    online_link TEXT,
    start_date TIMESTAMPTZ NOT NULL,
    end_date TIMESTAMPTZ NOT NULL,
    max_attendees INTEGER,
    current_attendees INTEGER DEFAULT 0,
    is_free BOOLEAN DEFAULT TRUE,
    price DECIMAL(10,2),
    host_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    host_type TEXT DEFAULT 'student',
    host_contact TEXT,
    status TEXT DEFAULT 'upcoming',
    is_public BOOLEAN DEFAULT TRUE,
    is_approved BOOLEAN DEFAULT FALSE,
    cover_image TEXT,
    gallery_images TEXT[],
    tags TEXT[],
    target_audience TEXT[],
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    CONSTRAINT events_category_check CHECK (category IN ('concert', 'meetup', 'workshop', 'seminar', 'cultural', 'sports', 'other')),
    CONSTRAINT events_type_check CHECK (event_type IN ('offline', 'online', 'hybrid')),
    CONSTRAINT events_status_check CHECK (status IN ('upcoming', 'ongoing', 'completed', 'cancelled'))
);

-- Event registrations table
CREATE TABLE event_registrations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status TEXT DEFAULT 'confirmed',
    registration_date TIMESTAMPTZ DEFAULT NOW(),
    payment_status TEXT DEFAULT 'pending',
    payment_id TEXT,
    amount_paid DECIMAL(10,2),
    checked_in BOOLEAN DEFAULT FALSE,
    check_in_time TIMESTAMPTZ,
    dietary_requirements TEXT,
    special_requests TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    UNIQUE(event_id, user_id)
);

-- Favorites table
CREATE TABLE event_favorites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    UNIQUE(event_id, user_id)
);

-- Notifications table
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type TEXT NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    link TEXT,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    CONSTRAINT notifications_type_check CHECK (type IN ('event_reminder', 'registration', 'update', 'approval'))
);

-- Categories table
CREATE TABLE event_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT UNIQUE NOT NULL,
    icon TEXT,
    color TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- STEP 3: ADD DEFAULT DATA
-- ============================================

-- Insert default categories
INSERT INTO event_categories (name, icon, color) VALUES
    ('concert', '🎵', '#FF6B6B'),
    ('meetup', '🤝', '#4ECDC4'),
    ('workshop', '🛠️', '#45B7D1'),
    ('seminar', '📚', '#96CEB4'),
    ('cultural', '🎭', '#FF9A9E'),
    ('sports', '⚽', '#FFB74D');

-- ============================================
-- STEP 4: ADD TEST DATA (AUTOMATIC, NO COPYING!)
-- ============================================

-- This creates a user and an event automatically
DO $$
DECLARE
    test_user_id UUID;
BEGIN
    -- Insert a test user
    INSERT INTO users (full_name, username, department, year_of_study)
    VALUES (
        'John Doe',
        'johndoe',
        'Computer Science',
        3
    ) RETURNING id INTO test_user_id;
    
    -- Insert a test event for this user
    INSERT INTO events (
        title,
        description,
        category,
        event_type,
        venue,
        start_date,
        end_date,
        max_attendees,
        is_free,
        host_id,
        status,
        is_approved,
        is_public
    ) VALUES (
        'College Tech Meetup 2026',
        'A gathering of tech enthusiasts for networking and learning',
        'meetup',
        'offline',
        'Main Auditorium',
        '2026-06-20 14:00:00+00',
        '2026-06-20 18:00:00+00',
        100,
        true,
        test_user_id,  -- Automatically uses the user ID from above
        'upcoming',
        true,
        true
    );
    
    -- Insert a second test event
    INSERT INTO events (
        title,
        description,
        category,
        event_type,
        venue,
        start_date,
        end_date,
        max_attendees,
        is_free,
        host_id,
        status,
        is_approved,
        is_public
    ) VALUES (
        'Summer Music Concert',
        'Annual summer concert with live bands',
        'concert',
        'offline',
        'Open Air Theater',
        '2026-07-15 19:00:00+00',
        '2026-07-15 23:00:00+00',
        500,
        false,
        test_user_id,  -- Same user
        'upcoming',
        true,
        true
    );
    
    RAISE NOTICE '✅ Test data created successfully! User ID: %', test_user_id;
END $$;


-- See all users
SELECT * FROM users;

-- See all events with host names
SELECT 
    e.title,
    e.category,
    e.start_date,
    u.full_name as host_name,
    u.department
FROM events e
JOIN users u ON e.host_id = u.id;

-- Get John Doe's user ID
DO $$
DECLARE
    john_id UUID;
BEGIN
    -- Get John's ID
    SELECT id INTO john_id FROM users WHERE full_name = 'John Doe' LIMIT 1;
    
    -- If John doesn't exist, create him
    IF john_id IS NULL THEN
        INSERT INTO users (full_name, username, department, year_of_study)
        VALUES ('John Doe', 'johndoe', 'Computer Science', 3)
        RETURNING id INTO john_id;
    END IF;
    
    -- Create a test event
    INSERT INTO events (
        title,
        description,
        category,
        event_type,
        venue,
        start_date,
        end_date,
        max_attendees,
        is_free,
        host_id,
        status,
        is_approved,
        is_public
    ) VALUES (
        'College Tech Meetup 2026',
        'A gathering of tech enthusiasts for networking and learning',
        'meetup',
        'offline',
        'Main Auditorium',
        '2026-06-20 14:00:00+00',
        '2026-06-20 18:00:00+00',
        100,
        true,
        john_id,
        'upcoming',
        true,
        true
    );
    
    RAISE NOTICE '✅ Event created with John Doe (ID: %)', john_id;
END $$;

SELECT 
    e.title,
    e.category,
    e.start_date,
    e.is_approved,
    e.is_public,
    u.full_name as host_name
FROM events e
JOIN users u ON e.host_id = u.id;

-- Check if RLS is enabled
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' AND tablename = 'events';

-- If RLS is enabled, check existing policies
SELECT * FROM pg_policies WHERE tablename = 'events';

-- Fix: Disable RLS for events (simplest solution)
ALTER TABLE events DISABLE ROW LEVEL SECURITY;

-- Or create a policy that allows all reads
DROP POLICY IF EXISTS events_read_all ON events;
CREATE POLICY events_read_all ON events FOR SELECT USING (true);

-- Also check users table
ALTER TABLE users DISABLE ROW LEVEL SECURITY;


-- 1. Disable RLS on both tables
ALTER TABLE events DISABLE ROW LEVEL SECURITY;
ALTER TABLE users DISABLE ROW LEVEL SECURITY;

-- 2. Verify RLS is now disabled
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' AND tablename IN ('events', 'users');

-- Get all user IDs
SELECT id, full_name, username FROM users;

-- Make all events public
UPDATE events SET is_approved = true, is_public = true;

-- Check if events exist
SELECT id, title, is_approved, is_public, host_id FROM events;

-- Check if the user exists
SELECT id, full_name, username FROM users WHERE id = 'fffdd61d-42ac-44d6-8850-e38294529bde';

-- If not found, create the user
INSERT INTO users (id, full_name, username, department, year_of_study, user_type)
VALUES (
  'fffdd61d-42ac-44d6-8850-e38294529bde',
  'John Doe',
  'johndoe',
  'Computer Science',
  3,
  'host'
) ON CONFLICT (id) DO NOTHING;

-- Verify again
SELECT id, full_name, username FROM users;

-- Step 1: Add missing columns
ALTER TABLE users ADD COLUMN IF NOT EXISTS user_type TEXT DEFAULT 'user';
ALTER TABLE users ADD COLUMN IF NOT EXISTS host_type TEXT DEFAULT 'student';
ALTER TABLE users ADD COLUMN IF NOT EXISTS organization TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_host_verified BOOLEAN DEFAULT false;

-- Step 2: Insert the user
INSERT INTO users (id, full_name, username, department, year_of_study)
VALUES (
  'fffdd61d-42ac-44d6-8850-e38294529bde',
  'John Doe',
  'johndoe',
  'Computer Science',
  3
) ON CONFLICT (id) DO NOTHING;

-- Step 3: Verify
SELECT id, full_name, username, department, year_of_study, user_type FROM users;

-- Update the trigger function to handle new columns
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (
        id, 
        full_name, 
        username, 
        department, 
        year_of_study,
        user_type,
        host_type,
        organization,
        is_host_verified
    )
    VALUES (
        NEW.id,
        NEW.raw_user_meta_data->>'full_name',
        NEW.raw_user_meta_data->>'username',
        NEW.raw_user_meta_data->>'department',
        (NEW.raw_user_meta_data->>'year_of_study')::INTEGER,
        COALESCE(NEW.raw_user_meta_data->>'user_type', 'user'),
        COALESCE(NEW.raw_user_meta_data->>'host_type', 'student'),
        NEW.raw_user_meta_data->>'organization',
        COALESCE((NEW.raw_user_meta_data->>'is_host_verified')::BOOLEAN, false)
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Recreate the trigger
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();


    -- Check if table exists
SELECT * FROM event_registrations LIMIT 1;

-- If not, create it
CREATE TABLE IF NOT EXISTS event_registrations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status TEXT DEFAULT 'confirmed',
    registration_date TIMESTAMPTZ DEFAULT NOW(),
    payment_status TEXT DEFAULT 'pending',
    checked_in BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(event_id, user_id)
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_registrations_event ON event_registrations(event_id);
CREATE INDEX IF NOT EXISTS idx_registrations_user ON event_registrations(user_id);

SELECT * FROM event_registrations;

-- Check all registrations
SELECT * FROM event_registrations;

-- Check registrations with event and user details
SELECT 
    er.id,
    e.title as event_name,
    u.full_name as attendee,
    er.status,
    er.registration_date
FROM event_registrations er
LEFT JOIN events e ON er.event_id = e.id
LEFT JOIN users u ON er.user_id = u.id
ORDER BY er.registration_date DESC;

-- Check registrations for the specific event (replace with your event ID)
-- Check registrations with event and user details
-- Check registrations for your specific event
SELECT 
    er.id,
    er.event_id,
    er.user_id,
    er.status,
    er.registration_date,
    e.title AS event_name,
    u.full_name AS attendee_name
FROM event_registrations er
LEFT JOIN events e ON er.event_id = e.id
LEFT JOIN users u ON er.user_id = u.id
WHERE er.event_id = '14315223-d4b3-412a-93c7-6e2c67971cd9'
ORDER BY er.registration_date DESC;

SELECT * FROM event_registrations;


-- See all registrations with event and user details
SELECT 
    er.id AS registration_id,
    er.event_id,
    e.title AS event_name,
    e.category AS event_category,
    er.user_id,
    u.full_name AS attendee_name,
    u.username AS attendee_username,
    er.status,
    er.registration_date,
    er.payment_status,
    er.checked_in
FROM event_registrations er
LEFT JOIN events e ON er.event_id = e.id
LEFT JOIN users u ON er.user_id = u.id
ORDER BY er.registration_date DESC;

-- Disable RLS on event_registrations table
ALTER TABLE event_registrations DISABLE ROW LEVEL SECURITY;
ALTER TABLE events DISABLE ROW LEVEL SECURITY;


-- Create contact_messages table
CREATE TABLE IF NOT EXISTS contact_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    email TEXT NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE contact_messages ENABLE ROW LEVEL SECURITY;

-- Allow anyone to insert
CREATE POLICY "Anyone can insert contact messages"
ON contact_messages
FOR INSERT
WITH CHECK (true);

-- Allow authenticated users to view
CREATE POLICY "Authenticated users can view contact messages"
ON contact_messages
FOR SELECT
USING (auth.role() = 'authenticated');

-- Check if table exists
SELECT EXISTS (
   SELECT FROM information_schema.tables 
   WHERE table_schema = 'public'
   AND table_name = 'contact_messages'
);

-- Check RLS status
SELECT 
    tablename, 
    rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' AND tablename = 'contact_messages';

-- Disable RLS
ALTER TABLE contact_messages DISABLE ROW LEVEL SECURITY;

-- Check columns
SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'contact_messages';


-- Test insert
INSERT INTO contact_messages (name, email, message)
VALUES ('Test User', 'test@example.com', 'This is a test message')
RETURNING *;
select * from contact_messeges;

SELECT * FROM contact_messages ORDER BY created_at DESC;

-- Add missing columns to users table
ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_url TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS bio TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS phone TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS social_links JSONB DEFAULT '{"linkedin": "", "github": "", "twitter": ""}';
ALTER TABLE users ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- Update trigger to include new fields
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (
        id, 
        full_name, 
        username, 
        email,
        department, 
        year_of_study,
        user_type,
        avatar_url,
        bio,
        phone,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        NEW.raw_user_meta_data->>'full_name',
        NEW.raw_user_meta_data->>'username',
        NEW.email,
        NEW.raw_user_meta_data->>'department',
        (NEW.raw_user_meta_data->>'year_of_study')::INTEGER,
        COALESCE(NEW.raw_user_meta_data->>'user_type', 'user'),
        NULL,
        NULL,
        NULL,
        NOW(),
        NOW()
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Recreate trigger
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();



    -- ============================================
-- STEP 1: Create the bucket (if not exists)
-- ============================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('event-images', 'event-images', true)
ON CONFLICT (id) DO NOTHING;

-- ============================================
-- STEP 2: Drop existing policies (if any)
-- ============================================
DROP POLICY IF EXISTS "Public read access" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can upload" ON storage.objects;
DROP POLICY IF EXISTS "Users can update their own images" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete their own images" ON storage.objects;

-- ============================================
-- STEP 3: Create policies
-- ============================================

-- 1. Public read access (anyone can view images)
CREATE POLICY "Public read access" ON storage.objects
FOR SELECT
USING ( bucket_id = 'event-images' );

-- 2. Authenticated users can upload images
CREATE POLICY "Authenticated users can upload" ON storage.objects
FOR INSERT
WITH CHECK ( 
  bucket_id = 'event-images' 
  AND auth.role() = 'authenticated'
);

-- 3. Users can update their own images
CREATE POLICY "Users can update their own images" ON storage.objects
FOR UPDATE
USING ( 
  bucket_id = 'event-images' 
  AND auth.uid()::text = (storage.foldername(name))[1]
);

-- 4. Users can delete their own images
CREATE POLICY "Users can delete their own images" ON storage.objects
FOR DELETE
USING ( 
  bucket_id = 'event-images' 
  AND auth.uid()::text = (storage.foldername(name))[1]
);

-- ============================================
-- STEP 4: Verify policies
-- ============================================
SELECT 
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies 
WHERE tablename = 'objects' 
AND schemaname = 'storage';

SELECT id, title, cover_image FROM events ORDER BY created_at DESC LIMIT 5;


-- Check if column exists
SELECT column_name FROM information_schema.columns 
WHERE table_name = 'events' AND column_name = 'current_attendees';

-- If not, add it
ALTER TABLE events ADD COLUMN IF NOT EXISTS current_attendees INTEGER DEFAULT 0;

-- Add status column if not exists (you might already have it)
ALTER TABLE events ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'upcoming';

-- Add cancelled_at column
ALTER TABLE events ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMPTZ;

-- Add cancellation_reason
ALTER TABLE events ADD COLUMN IF NOT EXISTS cancellation_reason TEXT;

-- Update existing events based on dates
UPDATE events 
SET status = 'completed' 
WHERE status = 'upcoming' 
AND end_date < NOW();

UPDATE events 
SET status = 'ongoing' 
WHERE status = 'upcoming' 
AND start_date <= NOW() 
AND end_date >= NOW();


-- First, drop the existing trigger and function
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user();

-- Recreate the function with proper error handling
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (
        id,
        full_name,
        username,
        avatar_url,
        bio,
        department,
        year_of_study,
        user_type,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
        COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
        NULL,
        NULL,
        COALESCE(NEW.raw_user_meta_data->>'department', NULL),
        (COALESCE(NEW.raw_user_meta_data->>'year_of_study', '0'))::INTEGER,
        COALESCE(NEW.raw_user_meta_data->>'user_type', 'user'),
        NOW(),
        NOW()
    );
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log the error and continue
        RAISE WARNING 'Error in handle_new_user: %', SQLERRM;
        RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Recreate the trigger
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

    SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'users';

ALTER TABLE users DISABLE ROW LEVEL SECURITY;
ALTER TABLE auth.users DISABLE ROW LEVEL SECURITY;


-- ============================================
-- STEP 1: Drop existing trigger and function
-- ============================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;

-- ============================================
-- STEP 2: Create the function with proper error handling
-- ============================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    username_val TEXT;
BEGIN
    -- Generate username from email if not provided
    username_val := COALESCE(
        NEW.raw_user_meta_data->>'username',
        split_part(NEW.email, '@', 1)
    );
    
    -- Insert into users table with all fields
    INSERT INTO public.users (
        id,
        full_name,
        username,
        avatar_url,
        bio,
        department,
        year_of_study,
        user_type,
        host_type,
        organization,
        is_host_verified,
        phone,
        social_links,
        is_verified,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
        username_val,
        NULL,
        NULL,
        COALESCE(NEW.raw_user_meta_data->>'department', NULL),
        (COALESCE(NEW.raw_user_meta_data->>'year_of_study', '0'))::INTEGER,
        COALESCE(NEW.raw_user_meta_data->>'user_type', 'user'),
        COALESCE(NEW.raw_user_meta_data->>'host_type', 'student'),
        COALESCE(NEW.raw_user_meta_data->>'organization', NULL),
        COALESCE((NEW.raw_user_meta_data->>'is_host_verified')::BOOLEAN, false),
        COALESCE(NEW.raw_user_meta_data->>'phone', NULL),
        COALESCE(NEW.raw_user_meta_data->>'social_links', '{}')::JSONB,
        false,
        NOW(),
        NOW()
    );
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log error but don't fail the transaction
        RAISE WARNING 'Error in handle_new_user: %', SQLERRM;
        RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================
-- STEP 3: Create the trigger
-- ============================================
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- STEP 4: Test with a manual user insert
-- ============================================
-- This will test if the trigger works
DO $$
DECLARE
    test_user_id UUID;
BEGIN
    -- Generate a test UUID
    test_user_id := gen_random_uuid();
    
    -- Insert a test user into auth.users
    INSERT INTO auth.users (
        id,
        instance_id,
        email,
        encrypted_password,
        email_confirmed_at,
        raw_user_meta_data,
        created_at,
        updated_at,
        confirmation_token,
        email_change,
        email_change_token_new,
        recovery_token
    )
    VALUES (
        test_user_id,
        '00000000-0000-0000-0000-000000000000',
        'test_trigger@example.com',
        crypt('password123', gen_salt('bf')),
        NOW(),
        '{"full_name": "Test Trigger User", "username": "testtrigger"}'::jsonb,
        NOW(),
        NOW(),
        '',
        '',
        '',
        ''
    );
    
    -- Check if user was created in public.users
    IF EXISTS (SELECT 1 FROM public.users WHERE id = test_user_id) THEN
        RAISE NOTICE '✅ Trigger is working! User created in public.users';
    ELSE
        RAISE NOTICE '❌ Trigger failed! User not found in public.users';
    END IF;
    
    -- Clean up test user
    DELETE FROM auth.users WHERE id = test_user_id;
END $$;

-- ============================================
-- STEP 5: Check existing users
-- ============================================
-- This shows users that have been created
SELECT 
    id,
    full_name,
    username,
    user_type,
    created_at
FROM public.users
ORDER BY created_at DESC
LIMIT 5;

SELECT 
    id,
    full_name,
    username,
    email,
    user_type,
    created_at
FROM public.users
ORDER BY created_at DESC
LIMIT 5;

-- Show users with their emails from auth.users
SELECT 
    u.id,
    u.full_name,
    u.username,
    u.user_type,
    u.created_at,
    au.email  -- ✅ Email comes from auth.users
FROM public.users u
LEFT JOIN auth.users au ON u.id = au.id
ORDER BY u.created_at DESC
LIMIT 5;


-- First, find your user ID
SELECT id, email FROM auth.users WHERE email = '202304042.alvinakml@student.xavier.ac.in';

-- Then insert your profile (replace YOUR_USER_ID_HERE with your actual ID)
INSERT INTO public.users (
    id,
    full_name,
    username,
    user_type,
    created_at,
    updated_at
)
VALUES (
    '72c9b902-abb4-430b-8942-b15b9dae6a68',  -- Your user ID
    'ALVINA PARMAR',
    'alvinaparmar',
    'user',
    NOW(),
    NOW()
) ON CONFLICT (id) DO NOTHING;

SELECT 
    u.id,
    u.full_name,
    u.username,
    u.user_type,
    au.email
FROM public.users u
LEFT JOIN auth.users au ON u.id = au.id
WHERE u.id = '72c9b902-abb4-430b-8942-b15b9dae6a68';

-- Drop existing trigger
-- Drop existing trigger and function
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;

-- Create a SIMPLE, RELIABLE function
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    -- Insert into users table with basic fields
    INSERT INTO public.users (
        id,
        full_name,
        username,
        user_type,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
        'user',
        NOW(),
        NOW()
    );
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log error but don't fail the transaction
        RAISE WARNING 'Error in handle_new_user: %', SQLERRM;
        RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create the trigger
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

-- Test the trigger
DO $$
DECLARE
    test_user_id UUID;
BEGIN
    test_user_id := gen_random_uuid();
    
    INSERT INTO auth.users (
        id,
        instance_id,
        email,
        encrypted_password,
        email_confirmed_at,
        raw_user_meta_data,
        created_at,
        updated_at,
        confirmation_token,
        email_change,
        email_change_token_new,
        recovery_token
    )
    VALUES (
        test_user_id,
        '00000000-0000-0000-0000-000000000000',
        'test_trigger@example.com',
        crypt('password123', gen_salt('bf')),
        NOW(),
        '{"full_name": "Test Trigger User", "username": "testtrigger"}'::jsonb,
        NOW(),
        NOW(),
        '',
        '',
        '',
        ''
    );
    
    IF EXISTS (SELECT 1 FROM public.users WHERE id = test_user_id) THEN
        RAISE NOTICE '✅ Trigger is working!';
    ELSE
        RAISE NOTICE '❌ Trigger failed!';
    END IF;
    
    DELETE FROM auth.users WHERE id = test_user_id;
END $$;



-- Enable RLS on users table (if not already enabled)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any
DROP POLICY IF EXISTS "Users can view own profile" ON public.users;
DROP POLICY IF EXISTS "Users can update own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;

-- Create policy for SELECT (view own profile)
CREATE POLICY "Users can view own profile"
ON public.users
FOR SELECT
USING (auth.uid() = id);

-- Create policy for INSERT (create own profile)
CREATE POLICY "Users can insert own profile"
ON public.users
FOR INSERT
WITH CHECK (auth.uid() = id);

-- Create policy for UPDATE (update own profile)
CREATE POLICY "Users can update own profile"
ON public.users
FOR UPDATE
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Grant permissions
GRANT ALL ON public.users TO authenticated;
GRANT ALL ON public.users TO service_role;

-- Verify policies
SELECT * FROM pg_policies WHERE tablename = 'users';


-- Disable RLS on users table
ALTER TABLE public.users DISABLE ROW LEVEL SECURITY;

-- Also disable RLS on events and contact_messages
ALTER TABLE public.events DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_registrations DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_messages DISABLE ROW LEVEL SECURITY;

-- Verify RLS is disabled
SELECT 
    tablename, 
    rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' 
AND tablename IN ('users', 'events', 'event_registrations', 'contact_messages');


-- Disable RLS on all tables for admin access
ALTER TABLE public.users DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.events DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_registrations DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_messages DISABLE ROW LEVEL SECURITY;

-- Verify RLS is disabled
SELECT 
    tablename, 
    rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' 
AND tablename IN ('users', 'events', 'event_registrations', 'contact_messages');


-- Get all table schemas
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
ORDER BY table_name, ordinal_position;