use StudentKnowledgeTesting
go

-- 1. Балл студента за последнюю завершённую попытку ----------------------------------------------------------------------------------------------------------
create or alter function dbo.fnStudentScore(@StudentID int, @AssignmentID int)
returns decimal(5,2)
as
begin
declare @Score decimal(5,2)

select top 1 @Score = Score
from dbo.vAttemptResults
where StudentID = @StudentID
and AssignmentID = @AssignmentID
order by AttemptNumber desc

return @Score
end
go
-- Проверка функции fnStudentScore --
select dbo.fnStudentScore(1, 1) as Score
select dbo.fnStudentScore(2, 1) as Score
select dbo.fnStudentScore(3, 1) as Score
select dbo.fnStudentScore(4, 1) as Score
select dbo.fnStudentScore(5, 1) as Score
go


-- 2. Средний балл группы по назначенному тесту ----------------------------------------------------------------------------------------------------------
create or alter function dbo.fnGroupAverageScore(@AssignmentID int)
returns decimal(5,2)
as
begin
declare @AverageScore decimal(5,2)

select @AverageScore = avg(dbo.fnStudentScore(s.StudentID, @AssignmentID))
from dbo.Student s
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
where ta.AssignmentID = @AssignmentID

return @AverageScore
end
go
-- Проверка функции fnGroupAverageScore --
select dbo.fnGroupAverageScore(1) as AverageScore
select dbo.fnGroupAverageScore(2) as AverageScore
select dbo.fnGroupAverageScore(3) as AverageScore
select dbo.fnGroupAverageScore(4) as AverageScore
select dbo.fnGroupAverageScore(5) as AverageScore
select dbo.fnGroupAverageScore(6) as AverageScore
go

-- 3. Студенты, не сдавшие тест после трёх попыток ----------------------------------------------------------------------------------------------------------
create or alter function dbo.fnFailedStudents(@AssignmentID int)
returns table
as
return
(
select StudentID, LastName, FirstName, GroupCode, Title, AttemptNumber, Score, PassingPercent
from dbo.vAttemptResults
where AssignmentID = @AssignmentID
and AttemptNumber = 3
and Result = N'Не сдал'
)
go
-- Проверка функции fnFailedStudents --
select * from dbo.fnFailedStudents(1)
select * from dbo.fnFailedStudents(2)
select * from dbo.fnFailedStudents(3)
select * from dbo.fnFailedStudents(4)
select * from dbo.fnFailedStudents(5)
select * from dbo.fnFailedStudents(6)
go
-- Проверка функции fnFailedStudents (в виде одной таблицы)
select ta.AssignmentID, f.*
from dbo.TestAssignment ta
cross apply dbo.fnFailedStudents(ta.AssignmentID) f
order by ta.AssignmentID
go


