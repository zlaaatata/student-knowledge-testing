use StudentKnowledgeTesting
go

--1. Проверка попыток тестирования ----------------------------------------------------------------------------------------------------------
--корректность записей в Attempt
create or alter trigger dbo.trgCheckAttempt
on dbo.Attempt
after insert, update, delete
as
begin
set nocount on;

--проверка принадлежности студента к назначенной группе
if exists (
select *
from inserted i
join dbo.Student s on i.StudentID = s.StudentID
join dbo.TestAssignment ta on i.AssignmentID = ta.AssignmentID
where s.GroupID <> ta.GroupID
)
throw 50011, N'Тест не назначен группе студента', 1;
--проверка последовательности попыток
if exists (
select *
from dbo.Attempt a
join (
select StudentID, AssignmentID from inserted
union
select StudentID, AssignmentID from deleted
) p on a.StudentID = p.StudentID and a.AssignmentID = p.AssignmentID
where a.AttemptNumber > 1 and not exists (
select *
from dbo.Attempt
where StudentID = a.StudentID and AssignmentID = a.AssignmentID and AttemptNumber = a.AttemptNumber - 1 and CompletedAt is not null
)
)
throw 50012, N'Предыдущая попытка отсутствует или не завершена', 1;
end
go

-- Проверка trgCheckAttempt --
--проверка корректного добавления попытки (успешное добавление)
begin tran

insert into dbo.Attempt (AssignmentID, StudentID, TeacherID, AttemptNumber)
values (1, 4, 1, 1)

select *
from dbo.Attempt
where AssignmentID = 1 and StudentID = 4

rollback tran
go
--проверка принадлежности студента группе которой назначен тест (чужая группа)
insert into dbo.Attempt (AssignmentID, StudentID, TeacherID, AttemptNumber)
values (3, 4, 1, 1)
go
--проверка последовательности попыток (пропуск попыток)
insert into dbo.Attempt (AssignmentID, StudentID, TeacherID, AttemptNumber)
values (1, 4, 1, 3)
go
--проверка завершённости предыдущей попытки (первая попытка не завершена)
insert into dbo.Attempt (AssignmentID, StudentID, TeacherID, AttemptNumber)
values (1, 5, 1, 2)
go


--2. Проверка ответов студентов ----------------------------------------------------------------------------------------------------------
--корректность ответов в AttemptAnswer
create or alter trigger dbo.trgCheckAttemptAnswer
on dbo.AttemptAnswer
after insert, update, delete
as
begin
set nocount on;

--проверка завершённости попытки
if exists (
select *
from (
select AttemptID from inserted
union
select AttemptID from deleted
) p
join dbo.Attempt a on p.AttemptID = a.AttemptID
where a.CompletedAt is not null
)
throw 50013, N'Нельзя изменять ответы завершённой попытки', 1;

--проверка принадлежности варианта ответа вопросу
if exists (
select *
from inserted i
join dbo.AnswerOption ao on i.AnswerOptionID = ao.AnswerOptionID
where i.QuestionID <> ao.QuestionID
)
throw 50014, N'Вариант ответа не относится к данному вопросу', 1;

--проверка принадлежности вопроса тесту
if exists (
select *
from inserted i
join dbo.Attempt a on i.AttemptID = a.AttemptID
join dbo.TestAssignment ta on a.AssignmentID = ta.AssignmentID
where not exists (
select *
from dbo.TestQuestion
where TestID = ta.TestID and QuestionID = i.QuestionID
)
)
throw 50015, N'Вопрос не относится к данному тесту', 1;
end
go

-- Проверка trgCheckAttemptAnswer --
--проверка добавления и изменения ответа (успешное добавление и обновление)
begin tran
insert into dbo.AttemptAnswer (AttemptID, QuestionID, AnswerOptionID)
values (7, 3, 9)
select *
from dbo.AttemptAnswer
where AttemptID = 7 and QuestionID = 3
update dbo.AttemptAnswer
set AnswerOptionID = 10
where AttemptID = 7 and QuestionID = 3
select *
from dbo.AttemptAnswer
where AttemptID = 7 and QuestionID = 3
rollback tran
go
--проверка принадлежности варианта ответа вопросу (ответ от другого вопроса)
insert into dbo.AttemptAnswer (AttemptID, QuestionID, AnswerOptionID)
values (7, 3, 13)
go
--проверка принадлежности вопроса тесту (вопрос из другого теста)
insert into dbo.AttemptAnswer (AttemptID, QuestionID, AnswerOptionID)
values (7, 6, 23)
go
--проверка запрета изменения ответа завершённой попытки (попытка завершена)
update dbo.AttemptAnswer
set AnswerOptionID = 1
where AttemptID = 1 and QuestionID = 1
go
--проверка запрета удаления ответа завершённой попытки (попытка завершена)
delete from dbo.AttemptAnswer
where AttemptID = 1 and QuestionID = 1
go


--3. Проверка вопросов теста ----------------------------------------------------------------------------------------------------------
create or alter trigger dbo.trgCheckTestQuestion
on dbo.TestQuestion
after insert, update
as
begin
set nocount on;

--проверка соответствия дисциплин
if exists (
select *
from inserted i
join dbo.Test t on i.TestID = t.TestID
join dbo.Question q on i.QuestionID = q.QuestionID
where t.DisciplineID <> q.DisciplineID
)
throw 50016, N'Вопрос относится к другой дисциплине', 1;
end
go

-- Проверка trgCheckTestQuestion --
--проверка корректного изменения порядка вопроса (успешное обновление)
begin tran
select *
from dbo.TestQuestion
where TestID = 1

update dbo.TestQuestion
set QuestionOrder = 6
where TestID = 1 and QuestionID = 5

select *
from dbo.TestQuestion
where TestID = 1

rollback tran
go
--проверка добавления вопроса другой дисциплины (разные дисциплины)
insert into dbo.TestQuestion (TestID, QuestionID, QuestionOrder)
values (1, 6, 6)
go
--проверка замены вопроса вопросом другой дисциплины (разные дисциплины)
update dbo.TestQuestion
set QuestionID = 6
where TestID = 1 and QuestionID = 5
go