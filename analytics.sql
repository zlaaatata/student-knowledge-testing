use StudentKnowledgeTesting
go

--учебные данные. Для запуска нужны dbo.fnStudentScore и dbo.vAttemptResults
--каждый запрос можно выполнять отдельно в базе StudentKnowledgeTesting
--состав группы берём на момент отчёта

--1. Воронка тестирования
--одна строка до подсчёта = один студент и одно назначение его группе
--первую попытку берём, чтобы пересдачи не увеличивали число строк
--начать вторую попытку можно только после завершения первой
--функция возвращает балл за последнюю завершённую попытку
select count(*) as Assigned, count(a.AttemptID) as Started, count(a.CompletedAt) as Completed,
count(case when dbo.fnStudentScore(s.StudentID, ta.AssignmentID) >= t.PassingPercent then 1 end) as Passed
from dbo.Student s
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
join dbo.Test t on ta.TestID = t.TestID
left join dbo.Attempt a on a.StudentID = s.StudentID and a.AssignmentID = ta.AssignmentID and a.AttemptNumber = 1;
go

--2. Участие в тестировании по группам и тестам
--у каждого студента по назначению ровно один из трёх статусов
--если студент начал пересдачу, у него уже есть завершённая попытка
select sg.GroupCode, t.Title, ta.AssignmentID, count(*) as Assigned,
count(*) - count(a.AttemptID) as NotStarted,
count(a.AttemptID) - count(a.CompletedAt) as StartedOnly,
count(a.CompletedAt) as Completed,
cast(100.0 * count(a.CompletedAt) / count(*) as decimal(5,2)) as CompletionPct
from dbo.Student s
join dbo.StudentGroup sg on s.GroupID = sg.GroupID
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
join dbo.Test t on ta.TestID = t.TestID
left join dbo.Attempt a on a.StudentID = s.StudentID and a.AssignmentID = ta.AssignmentID and a.AttemptNumber = 1
group by sg.GroupCode, t.Title, ta.AssignmentID
order by NotStarted desc, ta.AssignmentID;
go

--3. Доля сдавших среди завершивших по дисциплинам
--для каждой пары студент и назначение учитываем только последний завершённый результат
--PassRatePct использует порог каждого теста, AtLeast60Pct показывает долю с баллом от 60
--если завершённых попыток нет, оба процента равны null
select d.Name as Discipline, count(*) as Assigned, count(x.Score) as Completed,
count(case when x.Score >= x.PassingPercent then 1 end) as Passed,
cast(100.0 * count(case when x.Score >= x.PassingPercent then 1 end) / nullif(count(x.Score), 0) as decimal(5,2)) as PassRatePct,
cast(100.0 * count(case when x.Score >= 60 then 1 end) / nullif(count(x.Score), 0) as decimal(5,2)) as AtLeast60Pct,
cast(avg(x.Score) as decimal(5,2)) as AverageScore
from (
select t.DisciplineID, t.PassingPercent, dbo.fnStudentScore(s.StudentID, ta.AssignmentID) as Score
from dbo.Student s
join dbo.TestAssignment ta on s.GroupID = ta.GroupID
join dbo.Test t on ta.TestID = t.TestID
) x
join dbo.Discipline d on x.DisciplineID = d.DisciplineID
group by d.DisciplineID, d.Name
order by PassRatePct, d.Name;
go

--4. Вопросы с самой низкой долей правильных ответов
--берём первые завершённые попытки, чтобы пересдачи не влияли на сравнение
--пропущенный вопрос учитываем в общем количестве, отдельно от неверного ответа
select t.Title, q.QuestionID, q.QuestionText, count(*) as Total,
count(case when ao.IsCorrect = 1 then 1 end) as Correct,
count(case when ao.IsCorrect = 0 then 1 end) as Wrong,
count(*) - count(aa.AttemptAnswerID) as Skipped,
cast(100.0 * count(case when ao.IsCorrect = 1 then 1 end) / count(*) as decimal(5,2)) as CorrectPct
from dbo.Attempt a
join dbo.TestAssignment ta on a.AssignmentID = ta.AssignmentID
join dbo.Test t on ta.TestID = t.TestID
join dbo.TestQuestion tq on t.TestID = tq.TestID
join dbo.Question q on tq.QuestionID = q.QuestionID
left join dbo.AttemptAnswer aa on a.AttemptID = aa.AttemptID and q.QuestionID = aa.QuestionID
left join dbo.AnswerOption ao on aa.AnswerOptionID = ao.AnswerOptionID and aa.QuestionID = ao.QuestionID
where a.AttemptNumber = 1 and a.CompletedAt is not null
group by t.TestID, t.Title, q.QuestionID, q.QuestionText
order by CorrectPct, q.QuestionID, t.TestID;
go

--5. Изменение балла при пересдаче
--сравниваем только соседние завершённые попытки одного студента по одному назначению
--изменение балла измеряем в процентных пунктах
select p.AttemptNumber as PreviousAttempt, n.AttemptNumber as NextAttempt, count(*) as PairsCompared,
cast(avg(p.Score) as decimal(5,2)) as AverageBefore,
cast(avg(n.Score) as decimal(5,2)) as AverageAfter,
cast(avg(n.Score - p.Score) as decimal(6,2)) as ChangePP,
count(case when n.Score > p.Score then 1 end) as Improved,
count(case when p.Score < p.PassingPercent and n.Score >= n.PassingPercent then 1 end) as FailedToPassed
from dbo.vAttemptResults p
join dbo.vAttemptResults n on p.StudentID = n.StudentID and p.AssignmentID = n.AssignmentID and n.AttemptNumber = p.AttemptNumber + 1
group by p.AttemptNumber, n.AttemptNumber
order by p.AttemptNumber;
go
