import { Injectable, UnauthorizedException, ConflictException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import * as bcrypt from 'bcrypt';
import { db } from '../../database/kysely';
import { sql } from 'kysely';

@Injectable()
export class AuthService {
  constructor(
    private jwtService: JwtService,
    private configService: ConfigService,
  ) {}

  async validateUser(email: string, password: string): Promise<any> {
    const user = await db
      .selectFrom('users')
      .selectAll()
      .where('email', '=', email.toLowerCase())
      .where('is_active', '=', true)
      .where('deleted_at', 'is', null)
      .executeTakeFirst();

    if (!user) throw new UnauthorizedException('Invalid credentials');

    const valid = await bcrypt.compare(password, user.password_hash);
    if (!valid) throw new UnauthorizedException('Invalid credentials');

    const { password_hash, ...result } = user;
    return result;
  }

  async login(user: any) {
    const payload = { sub: user.id, email: user.email, role: user.role };

    const [accessToken, refreshToken] = await Promise.all([
      this.jwtService.signAsync(payload),
      this.jwtService.signAsync(
        { sub: user.id },
        {
          secret: this.configService.get('jwt.refreshSecret'),
          expiresIn: this.configService.get('jwt.refreshExpiresIn'),
        },
      ),
    ]);

    await db
      .insertInto('user_sessions')
      .values({
        user_id: user.id,
        token: accessToken,
        refresh_token: refreshToken,
        expires_at: sql`NOW() + INTERVAL '1 day'`,
        refresh_expires_at: sql`NOW() + INTERVAL '7 days'`,
        is_active: true,
      })
      .execute();

    await db
      .updateTable('users')
      .set({ last_login_at: sql`NOW()`, login_count: sql`login_count + 1` })
      .where('id', '=', user.id)
      .execute();

    return {
      access_token: accessToken,
      refresh_token: refreshToken,
      user: {
        id: user.id,
        email: user.email,
        firstName: user.first_name,
        lastName: user.last_name,
        role: user.role,
      },
    };
  }

  async register(dto: any) {
    const existing = await db
      .selectFrom('users')
      .select('id')
      .where('email', '=', dto.email.toLowerCase())
      .executeTakeFirst();

    if (existing) throw new ConflictException('Email already registered');

    const hashed = await bcrypt.hash(dto.password, 10);

    const [user] = await db
      .insertInto('users')
      .values({
        email: dto.email.toLowerCase(),
        password_hash: hashed,
        first_name: dto.firstName,
        last_name: dto.lastName,
        role: dto.role || 'technician',
        is_active: true,
        email_verified: false,
        created_at: sql`NOW()`,
        updated_at: sql`NOW()`,
      })
      .returning(['id', 'email', 'first_name', 'last_name', 'role'])
      .execute();

    if (dto.role === 'technician' || dto.role === 'field_supervisor') {
      await db
        .insertInto('employees')
        .values({
          user_id: user.id,
          employee_number: `EMP-${Date.now()}`,
          employment_status: 'active',
          hire_date: sql`CURRENT_DATE`,
          job_title: dto.role === 'field_supervisor' ? 'Field Supervisor' : 'Technician',
          created_at: sql`NOW()`,
          updated_at: sql`NOW()`,
        })
        .execute();
    }

    return user;
  }

  async refreshToken(refreshToken: string) {
    try {
      const payload = await this.jwtService.verifyAsync(refreshToken, {
        secret: this.configService.get('jwt.refreshSecret'),
      });

      const session = await db
        .selectFrom('user_sessions')
        .selectAll()
        .where('refresh_token', '=', refreshToken)
        .where('is_active', '=', true)
        .where('refresh_expires_at', '>', sql`NOW()`)
        .executeTakeFirst();

      if (!session) throw new UnauthorizedException();

      const user = await db
        .selectFrom('users')
        .select(['id', 'email', 'role', 'first_name', 'last_name'])
        .where('id', '=', payload.sub)
        .where('is_active', '=', true)
        .executeTakeFirst();

      if (!user) throw new UnauthorizedException();

      const newAccessToken = await this.jwtService.signAsync({
        sub: user.id,
        email: user.email,
        role: user.role,
      });

      return { access_token: newAccessToken, user };
    } catch {
      throw new UnauthorizedException('Invalid refresh token');
    }
  }

  async logout(userId: string, token: string) {
    await db
      .updateTable('user_sessions')
      .set({ is_active: false, revoked_at: sql`NOW()` })
      .where('user_id', '=', userId)
      .where('token', '=', token)
      .execute();
  }
}
