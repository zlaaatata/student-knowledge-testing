use StudentKnowledgeTesting
go

-- 1. Контактные данные студентов ----------------------------------------------------------------------------------------------------------
create or alter view dbo.vStudentContacts
as
select StudentID, GroupID, LastName, FirstName, Email
from dbo.Student
go
select *
from dbo.vStudentContacts

go
-- 2. Результаты завершённых попыток тестирования ----------------------------------------------------------------------------------------------------------
create or alter view dbo.vAttemptResults
as
select a.AttemptID, a.AssignmentID, s.StudentID, s.LastName, s.FirstName, sg.GroupCode, t.Title, a.AttemptNumber,
count(tq.QuestionID) as TotalQuestions,
sum(cast(isnull(ao.IsCorrect, 0) as int)) as CorrectAnswers,
cast(100.0 * sum(cast(isnull(ao.IsCorrect, 0) as int)) / count(tq.QuestionID) as decimal(5,2)) as Score,
t.PassingPercent,
case
when 100.0 * sum(cast(isnull(ao.IsCorrect, 0) as int)) / count(tq.QuestionID) >= t.PassingPercent
then N'Сдал'
else N'Не сдал'
end as Result

from dbo.Attempt a
join dbo.Student s on a.StudentID = s.StudentID
join dbo.StudentGroup sg on s.GroupID = sg.GroupID
join dbo.TestAssignment ta on a.AssignmentID = ta.AssignmentID
join dbo.Test t on ta.TestID = t.TestID
join dbo.TestQuestion tq on t.TestID = tq.TestID
left join dbo.AttemptAnswer aa on a.AttemptID = aa.AttemptID
and tq.QuestionID = aa.QuestionID
left join dbo.AnswerOption ao on aa.AnswerOptionID = ao.AnswerOptionID
and aa.QuestionID = ao.QuestionID
where a.CompletedAt is not null
group by a.AttemptID, a.AssignmentID, s.StudentID, s.LastName, s.FirstName, sg.GroupCode, t.Title, a.AttemptNumber, t.PassingPercent
go

-- 3. Студенты, не приступавшие к тестированию ----------------------------------------------------------------------------------------------------------
create or alter view dbo.vNotStartedStudents
as
select s.StudentID, s.LastName, s.FirstName, sg.GroupCode, ta.AssignmentID, t.Title
from dbo.Student s
join dbo.StudentGroup sg on s.GroupID = sg.GroupID
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
join dbo.Test t on ta.TestID = t.TestID
left join dbo.Attempt a on s.StudentID = a.StudentID
and ta.AssignmentID = a.AssignmentID
where a.AttemptID is null
go


--ПРИМЕРЫ РАБОТЫ С ПРЕДСТАВЛЕНИЯМИ----------------------------------------------------------------------------------------------------------

-- 1. Просмотр контактных данных студентов --
select *
from dbo.vStudentContacts

-- Добавление студента
insert into dbo.vStudentContacts (GroupID, LastName, FirstName, Email)
values (1, N'Тестов', N'Александр', N'test@example.com')
select *
from dbo.vStudentContacts

-- Изменение имени студента
update dbo.vStudentContacts
set FirstName = N'Андрей'
where Email = N'test@example.com'
select *
from dbo.vStudentContacts

-- Удаление тестового студента
delete from dbo.vStudentContacts
where Email = N'test@example.com'
select *
from dbo.vStudentContacts

-- 2. Просмотр результатов завершённых попыток --
select *
from dbo.vAttemptResults
order by AttemptID

-- 3. Просмотр студентов, не приступавших к тестированию --
select *
from dbo.vNotStartedStudents
order by StudentID
go