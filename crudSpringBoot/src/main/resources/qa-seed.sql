CREATE TABLE IF NOT EXISTS public.qa_seed_history (
    seed_name VARCHAR(100) PRIMARY KEY,
    applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

WITH seed_run AS (
    INSERT INTO public.qa_seed_history (seed_name)
    VALUES ('students_v1')
    ON CONFLICT DO NOTHING
    RETURNING seed_name
)
INSERT INTO public.student (id, name, course, score)
SELECT
    nextval('public.student_seq'),
    CASE n
        WHEN 1 THEN 'Jan Kowalski'
        WHEN 2 THEN 'Anna Kowalska'
        WHEN 3 THEN 'Jan Kowalski'
        WHEN 4 THEN 'Łukasz Wiśniewski'
        WHEN 5 THEN 'Іван Петренко'
        WHEN 6 THEN 'Anne-Marie Smith'
        WHEN 7 THEN 'Patrick O''Connor'
        WHEN 8 THEN 'José García'
        WHEN 9 THEN repeat('A', 100)
        ELSE 'Student ' || n
    END,
    (ARRAY[
        'Computer Science',
        'Mathematics',
        'English',
        'Physics',
        'Economics',
        'Software Testing'
    ])[1 + (n - 1) % 6],
    1 + (n - 1) % 10
FROM generate_series(1, 100) AS s(n)
CROSS JOIN seed_run
WHERE NOT EXISTS (SELECT 1 FROM public.student);