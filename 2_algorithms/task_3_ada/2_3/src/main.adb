with Ada.Text_IO;
with Ada.Integer_Text_IO;

procedure Main is

   A, B : Integer;
   GCD_Result : Integer;
   X, Y : Integer;

   -- Рекурсивный алгоритм Евклида
   function GCD(A, B : Integer) return Integer is
   begin
      if B = 0 then
         return abs A;
      else
         return GCD(B, A mod B);
      end if;
   end GCD;

   -- Рекурсивный расширенный алгоритм Евклида
   procedure Extended_GCD(
      A, B : Integer;
      X, Y, G : out Integer
   ) is
      X1, Y1, G1 : Integer;
   begin
      if B = 0 then
         G := abs A;

         if A < 0 then
            X := -1;
         else
            X := 1;
         end if;

         Y := 0;

      else
         Extended_GCD(B, A mod B, X1, Y1, G1);

         X := Y1;
         Y := X1 - (A / B) * Y1;
         G := G1;
      end if;
   end Extended_GCD;

begin
   Ada.Text_IO.Put_Line("Recursive GCD and Extended GCD");
   Ada.Text_IO.Put_Line("--------------------------------");

   Ada.Text_IO.Put("Enter first number (A): ");
   Ada.Integer_Text_IO.Get(A);

   Ada.Text_IO.Put("Enter second number (B): ");
   Ada.Integer_Text_IO.Get(B);

   -- Вычисление обычного НОД
   GCD_Result := GCD(A, B);

   -- Вычисление расширенного НОД
   Extended_GCD(A, B, X, Y, GCD_Result);

   Ada.Text_IO.New_Line;
   Ada.Text_IO.Put_Line("Results:");
   Ada.Text_IO.Put("GCD(A, B) = ");
   Ada.Integer_Text_IO.Put(GCD_Result);
   Ada.Text_IO.New_Line;

   Ada.Text_IO.Put("X = ");
   Ada.Integer_Text_IO.Put(X);
   Ada.Text_IO.New_Line;

   Ada.Text_IO.Put("Y = ");
   Ada.Integer_Text_IO.Put(Y);
   Ada.Text_IO.New_Line;

   Ada.Text_IO.New_Line;
   Ada.Text_IO.Put_Line("Verification:");
   Ada.Integer_Text_IO.Put(A);
   Ada.Text_IO.Put(" * ");
   Ada.Integer_Text_IO.Put(X);
   Ada.Text_IO.Put(" + ");
   Ada.Integer_Text_IO.Put(B);
   Ada.Text_IO.Put(" * ");
   Ada.Integer_Text_IO.Put(Y);
   Ada.Text_IO.Put(" = ");
   Ada.Integer_Text_IO.Put(A * X + B * Y);
   Ada.Text_IO.New_Line;

end Main;
