use StudentKnowledgeTesting
go

-- 1. Начало новой попытки тестирования ----------------------------------------------------------------------------------------------------------
create or alter procedure dbo.uspStartAttempt
@StudentID int,
@AssignmentID int,
@TeacherID int
as
begin
declare @AttemptNumber int;

--проверка принадлежности студента к назначенной группе
if not exists (
select *
from dbo.Student s
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
where s.StudentID = @StudentID and ta.AssignmentID = @AssignmentID
)
throw 50001, N'Тест не назначен группе студента', 1;
--проверка существования преподавателя
if not exists (
select *
from dbo.Teacher
where TeacherID = @TeacherID
)
throw 50002, N'Преподаватель не найден', 1;
--проверка наличия незавершённой попытки
if exists (
select *
from dbo.Attempt
where StudentID = @StudentID and AssignmentID = @AssignmentID and CompletedAt is null
)
throw 50003, N'Предыдущая попытка не завершена', 1;
--определение номера новой попытки
select @AttemptNumber = isnull(max(AttemptNumber), 0) + 1
from dbo.Attempt
where StudentID = @StudentID and AssignmentID = @AssignmentID;
--проверка количества попыток
if @AttemptNumber > 3
throw 50004, N'Все три попытки использованы', 1;
--создание новой попытки
insert into dbo.Attempt (AssignmentID, StudentID, TeacherID, AttemptNumber)
values (@AssignmentID, @StudentID, @TeacherID, @AttemptNumber);
--вывод созданной попытки
select *
from dbo.Attempt
where StudentID = @StudentID and AssignmentID = @AssignmentID and AttemptNumber = @AttemptNumber;
end
go

-- Проверка процедуры uspStartAttempt --
begin tran

exec dbo.uspStartAttempt --StudentID,AssignmentID,TeacherID
@StudentID = 4,
@AssignmentID = 1,
@TeacherID = 1

rollback tran
go
--превышение
select *
from dbo.vAttemptResults 
order by AttemptID
exec dbo.uspStartAttempt 3, 1, 1 --StudentID,AssignmentID,TeacherID
go
-- 2. Сохранение ответа студента ----------------------------------------------------------------------------------------------------------
create or alter procedure dbo.uspSaveAnswer
@AttemptID int,
@QuestionID int,
@AnswerOptionID int
as
begin

--проверка наличия незавершённой попытки
if not exists (
select *
from dbo.Attempt
where AttemptID = @AttemptID and CompletedAt is null
)
throw 50005, N'Попытка не существует или уже завершена', 1;
--проверка принадлежности вопроса тесту
if not exists (
select *
from dbo.Attempt a
join dbo.TestAssignment ta on a.AssignmentID = ta.AssignmentID
join dbo.TestQuestion tq on ta.TestID = tq.TestID
where a.AttemptID = @AttemptID and tq.QuestionID = @QuestionID
)
throw 50006, N'Вопрос не относится к данному тесту', 1;
--проверка принадлежности варианта ответа вопросу
if not exists (
select *
from dbo.AnswerOption
where AnswerOptionID = @AnswerOptionID and QuestionID = @QuestionID
)
throw 50007, N'Вариант ответа не относится к данному вопросу', 1;
--проверка наличия ранее сохранённого ответа
if exists (
select *
from dbo.AttemptAnswer
where AttemptID = @AttemptID and QuestionID = @QuestionID
)
update dbo.AttemptAnswer
set AnswerOptionID = @AnswerOptionID
where AttemptID = @AttemptID and QuestionID = @QuestionID;
else
insert into dbo.AttemptAnswer (AttemptID, QuestionID, AnswerOptionID)
values (@AttemptID, @QuestionID, @AnswerOptionID);
--вывод сохранённого ответа
select *
from dbo.AttemptAnswer
where AttemptID = @AttemptID and QuestionID = @QuestionID;
end
go

-- Проверка процедуры uspSaveAnswer --

begin tran
--добавление ответов
exec dbo.uspSaveAnswer 7, 3, 9 --AttemptID, QuestionID, AnswerOptionID
exec dbo.uspSaveAnswer 7, 4, 16
exec dbo.uspSaveAnswer 7, 5, 18
--изменение ответа
exec dbo.uspSaveAnswer 7, 3, 10

select *
from dbo.AttemptAnswer
where AttemptID = 7

rollback tran
go

-- 3. Завершение попытки тестирования ----------------------------------------------------------------------------------------------------------
create or alter procedure dbo.uspCompleteAttempt
@AttemptID int
as
begin

--проверка существования попытки
if not exists (
select *
from dbo.Attempt
where AttemptID = @AttemptID
)
throw 50008, N'Попытка не существует', 1;
--проверка завершённости попытки
if exists (
select *
from dbo.Attempt
where AttemptID = @AttemptID and CompletedAt is not null
)
throw 50009, N'Попытка уже завершена', 1;
--завершение попытки
update dbo.Attempt
set CompletedAt = sysdatetime()
where AttemptID = @AttemptID;
--вывод результата тестирования
select *
from dbo.vAttemptResults
where AttemptID = @AttemptID;
end
go

-- Проверка процедуры uspCompleteAttempt --
begin tran

exec dbo.uspCompleteAttempt 7

rollback tran
go

--4. Вывод результатов студентов группы ----------------------------------------------------------------------------------------------------------
create or alter procedure dbo.uspGroupResults
@AssignmentID int
as
begin

--проверка существования назначения
if not exists (
select *
from dbo.TestAssignment
where AssignmentID = @AssignmentID
)
throw 50010, N'Назначение теста не существует', 1;
--вывод результатов студентов
select s.StudentID, s.LastName, s.FirstName, sg.GroupCode, t.Title, a.AttemptNumber,
dbo.fnStudentScore(s.StudentID, @AssignmentID) as Score,
case
when a.AttemptID is null then N'Не приступил'
when a.CompletedAt is null then N'Не завершил'
when dbo.fnStudentScore(s.StudentID, @AssignmentID) >= t.PassingPercent then N'Сдал'
else N'Не сдал'
end as Result
from dbo.Student s
join dbo.StudentGroup sg on s.GroupID = sg.GroupID
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
join dbo.Test t on ta.TestID = t.TestID
outer apply (
select top 1 AttemptID, AttemptNumber, CompletedAt
from dbo.Attempt
where StudentID = s.StudentID and AssignmentID = ta.AssignmentID
order by AttemptNumber desc
) a
where ta.AssignmentID = @AssignmentID
order by s.LastName;
end
go

-- Проверка процедуры uspGroupResults -- 
exec dbo.uspGroupResults 1
go